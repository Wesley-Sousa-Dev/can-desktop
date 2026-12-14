import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import '../../core/config/app_config.dart';
import '../../domain/entities/game_installation.dart';
import '../../domain/repositories/game_installation_repository.dart';
import '../datasources/can_api_client.dart';
import '../mappers/api_mappers.dart';
import '../models/api_models.dart';

/// Pasta dos jogos instalados: %LOCALAPPDATA%\Can\Jogos. Fica fora da pasta do
/// programa porque o instalador põe a Can em "Arquivos de Programas", onde uma
/// conta comum do Windows não pode gravar.
String resolveDefaultGamesDirectory() {
  final localAppData = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
  return path.join(localAppData, AppConfig.appName, 'Jogos');
}

/// Assinatura do Process.start, trocada nos testes para não abrir programas de verdade.
typedef ProcessStarter =
    Future<Process> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
      ProcessStartMode mode,
    });

// Cada jogo fica em <pasta de jogos>/<id do jogo>, com um can-install.json que
// diz a versão e o executável. Download e extração usam pastas temporárias,
// então uma instalação interrompida nunca deixa um jogo pela metade.
class GameInstallationRepositoryImpl implements GameInstallationRepository {
  GameInstallationRepositoryImpl(this._apiClient, {required this._gamesDirectory, this._startProcess = Process.start});

  static const String _installManifestName = 'can-install.json';

  final CanApiClient _apiClient;
  final String _gamesDirectory;
  final ProcessStarter _startProcess;
  final Map<String, CancelToken> _activeDownloads = {};

  // O id vira nome de pasta; qualquer caractere fora do comum é trocado.
  String _folderNameFor(String gameId) => gameId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');

  @override
  Future<List<GamePackage>> getAvailablePackages() async {
    final data = await _apiClient.request('/library/packages', authenticated: true);
    final items = data is List ? data.whereType<JsonMap>() : const <JsonMap>[];
    return [for (final item in items) ?toGamePackage(item)];
  }

  @override
  Future<Map<String, InstalledGame>> getInstalledGames() async {
    final gamesDirectory = Directory(_gamesDirectory);
    if (!await gamesDirectory.exists()) {
      return {};
    }
    final installedGames = <String, InstalledGame>{};
    await for (final entity in gamesDirectory.list()) {
      final installedGame = entity is Directory ? await _readInstallation(entity) : null;
      if (installedGame != null) {
        installedGames[installedGame.gameId] = installedGame;
      }
    }
    return installedGames;
  }

  // Pastas sem o can-install.json (temporárias ou de outra coisa) e
  // instalações sem o executável não contam como jogo instalado.
  Future<InstalledGame?> _readInstallation(Directory installDirectory) async {
    final manifestFile = File(path.join(installDirectory.path, _installManifestName));
    try {
      final manifest = jsonDecode(await manifestFile.readAsString());
      if (manifest is! JsonMap) {
        return null;
      }
      final executablePath = _resolveExecutable(installDirectory.path, readString(manifest, 'executable'));
      if (executablePath == null || !await File(executablePath).exists()) {
        return null;
      }
      return InstalledGame(
        gameId: readString(manifest, 'gameId'),
        version: readString(manifest, 'version'),
        executablePath: executablePath,
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  // O executável vem da API: o caminho não pode sair da pasta do jogo.
  String? _resolveExecutable(String installDirectory, String executable) {
    if (executable.isEmpty) {
      return null;
    }
    final executablePath = path.normalize(path.join(installDirectory, executable));
    return path.isWithin(installDirectory, executablePath) ? executablePath : null;
  }

  @override
  Future<InstalledGame> install(GamePackage gamePackage, {required void Function(InstallProgress) onProgress}) async {
    final folderName = _folderNameFor(gamePackage.gameId);
    final installDirectory = path.join(_gamesDirectory, folderName);
    if (_resolveExecutable(installDirectory, gamePackage.executable) == null) {
      throw const InstallationFailure('O instalador deste jogo é inválido. Avise o suporte da Can.');
    }
    final packagePath = path.join(_gamesDirectory, '.downloads', '$folderName.zip');
    final stagingDirectory = path.join(_gamesDirectory, '.installing', folderName);
    final cancelToken = CancelToken();
    _activeDownloads[gamePackage.gameId] = cancelToken;

    try {
      await Directory(path.dirname(packagePath)).create(recursive: true);
      onProgress(const InstallProgress.starting());
      await _apiClient.downloadToFile(
        '/library/${Uri.encodeComponent(gamePackage.gameId)}/package',
        packagePath,
        cancelToken: cancelToken,
        onReceiveProgress: (receivedBytes, totalBytes) {
          final expectedBytes = totalBytes > 0 ? totalBytes : gamePackage.sizeInBytes;
          onProgress(
            InstallProgress(
              InstallStage.downloading,
              fraction: expectedBytes > 0 ? (receivedBytes / expectedBytes).clamp(0.0, 1.0) : null,
            ),
          );
        },
      );
      // Depois do download, conferir e extrair levam segundos e não têm como parar no meio.
      _activeDownloads.remove(gamePackage.gameId);

      onProgress(const InstallProgress(InstallStage.verifying));
      // Ler e calcular o SHA-256 de 100 MB fora da thread da interface, para a janela não travar.
      final checksum = await compute(_calculateSha256, packagePath);
      if (checksum != gamePackage.sha256) {
        throw const InstallationFailure('O download chegou incompleto ou corrompido. Tente instalar de novo.');
      }

      onProgress(const InstallProgress(InstallStage.extracting));
      await _deleteDirectory(stagingDirectory);
      await compute(_extractPackage, (packagePath: packagePath, outputDirectory: stagingDirectory));
      final stagedExecutable = _resolveExecutable(stagingDirectory, gamePackage.executable);
      if (stagedExecutable == null || !await File(stagedExecutable).exists()) {
        throw InstallationFailure(
          'O pacote do jogo não tem o arquivo ${gamePackage.executable}. Avise o suporte da Can.',
        );
      }
      await File(path.join(stagingDirectory, _installManifestName)).writeAsString(
        jsonEncode({
          'gameId': gamePackage.gameId,
          'version': gamePackage.version,
          'executable': gamePackage.executable,
          'installedAt': DateTime.now().toUtc().toIso8601String(),
        }),
      );

      // Só agora a instalação anterior sai: até aqui, ela continuava jogável.
      await _deleteDirectory(installDirectory);
      await Directory(stagingDirectory).rename(installDirectory);
      return InstalledGame(
        gameId: gamePackage.gameId,
        version: gamePackage.version,
        executablePath: _resolveExecutable(installDirectory, gamePackage.executable)!,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        throw const InstallationCancelled();
      }
      rethrow;
    } on FileSystemException {
      throw const InstallationFailure(
        'Não foi possível gravar o jogo no computador. Confira o espaço livre em disco e tente de novo.',
      );
    } on ArchiveException {
      throw const InstallationFailure('O pacote do jogo está corrompido. Tente instalar de novo.');
    } finally {
      _activeDownloads.remove(gamePackage.gameId);
      await _deleteFile(packagePath);
      await _deleteDirectory(stagingDirectory);
    }
  }

  @override
  void cancelInstallation(String gameId) => _activeDownloads[gameId]?.cancel();

  @override
  Future<void> uninstall(String gameId) async {
    try {
      await _deleteDirectory(path.join(_gamesDirectory, _folderNameFor(gameId)));
    } on FileSystemException {
      throw const InstallationFailure(
        'Não foi possível desinstalar. Feche o jogo, se ele estiver aberto, e tente de novo.',
      );
    }
  }

  @override
  Future<void> launch(InstalledGame installedGame) async {
    try {
      // Processo separado (detached): fechar a Can não fecha o jogo.
      await _startProcess(
        installedGame.executablePath,
        const [],
        workingDirectory: path.dirname(installedGame.executablePath),
        mode: ProcessStartMode.detached,
      );
    } on ProcessException {
      throw const InstallationFailure('Não foi possível abrir o jogo. Desinstale e instale de novo.');
    }
  }

  Future<void> _deleteDirectory(String directoryPath) async {
    final directory = Directory(directoryPath);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  // Limpeza de arquivo temporário: se falhar, não atrapalha a instalação.
  Future<void> _deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // O arquivo fica para a próxima instalação, que o sobrescreve.
    }
  }
}

// Funções de nível superior: o compute roda cada uma em outro isolate.

Future<String> _calculateSha256(String filePath) async {
  final digest = await sha256.bind(File(filePath).openRead()).first;
  return digest.toString();
}

// O archive recusa entradas que tentem sair da pasta de destino (zip slip).
Future<void> _extractPackage(({String packagePath, String outputDirectory}) paths) {
  return extractFileToDisk(paths.packagePath, paths.outputDirectory, throwOnError: true);
}
