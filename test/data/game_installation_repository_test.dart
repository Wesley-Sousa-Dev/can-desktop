import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:can_desktop/core/errors/app_exception.dart';
import 'package:can_desktop/data/datasources/can_api_client.dart';
import 'package:can_desktop/data/repositories/game_installation_repository_impl.dart';
import 'package:can_desktop/domain/entities/game_installation.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as path;

class _MockCanApiClient extends Mock implements CanApiClient {}

class _FakeProcess extends Fake implements Process {}

Uint8List _buildZip(Map<String, String> files) {
  final archive = Archive();
  for (final MapEntry(key: name, value: content) in files.entries) {
    archive.add(ArchiveFile.string(name, content));
  }
  return ZipEncoder().encodeBytes(archive);
}

GamePackage _packageFor(Uint8List zipBytes, {String executable = 'Jogo.exe', String? sha256Override}) {
  return GamePackage(
    gameId: '1127400',
    version: '160.8',
    executable: executable,
    sizeInBytes: zipBytes.length,
    sha256: sha256Override ?? sha256.convert(zipBytes).toString(),
  );
}

void main() {
  late Directory gamesDirectory;
  late _MockCanApiClient apiClient;
  late List<({String executable, String? workingDirectory, ProcessStartMode mode})> startedProcesses;
  late GameInstallationRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(CancelToken());
    registerFallbackValue((int receivedBytes, int totalBytes) {});
  });

  setUp(() {
    gamesDirectory = Directory.systemTemp.createTempSync('can-games-');
    apiClient = _MockCanApiClient();
    startedProcesses = [];
    repository = GameInstallationRepositoryImpl(
      apiClient,
      gamesDirectory: gamesDirectory.path,
      startProcess: (executable, arguments, {workingDirectory, mode = ProcessStartMode.normal}) async {
        startedProcesses.add((executable: executable, workingDirectory: workingDirectory, mode: mode));
        return _FakeProcess();
      },
    );
  });

  tearDown(() => gamesDirectory.deleteSync(recursive: true));

  // A API "entrega" o zip gravando os bytes no caminho pedido.
  void serveDownload(Uint8List zipBytes) {
    when(
      () => apiClient.downloadToFile(
        any(),
        any(),
        onReceiveProgress: any(named: 'onReceiveProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((invocation) async {
      File(invocation.positionalArguments[1] as String).writeAsBytesSync(zipBytes);
      final onReceiveProgress = invocation.namedArguments[#onReceiveProgress] as void Function(int, int)?;
      onReceiveProgress?.call(zipBytes.length ~/ 2, zipBytes.length);
      onReceiveProgress?.call(zipBytes.length, zipBytes.length);
    });
  }

  group('instalar', () {
    test('baixa, confere, extrai e registra o jogo instalado', () async {
      final zipBytes = _buildZip({'Jogo.exe': 'programa', 'dados/mapa.txt': 'mapa'});
      serveDownload(zipBytes);
      final stages = <InstallProgress>[];

      final installedGame = await repository.install(_packageFor(zipBytes), onProgress: stages.add);

      final installDirectory = path.join(gamesDirectory.path, '1127400');
      expect(installedGame.executablePath, path.join(installDirectory, 'Jogo.exe'));
      expect(File(path.join(installDirectory, 'dados', 'mapa.txt')).readAsStringSync(), 'mapa');
      expect(stages.map((progress) => progress.stage).toSet(), {
        InstallStage.downloading,
        InstallStage.verifying,
        InstallStage.extracting,
      });
      expect(stages.where((progress) => progress.fraction == 0.5), isNotEmpty);
      verify(
        () => apiClient.downloadToFile(
          '/library/1127400/package',
          any(),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
      expect(await repository.getInstalledGames(), {'1127400': installedGame});
      // O download temporário não fica ocupando espaço.
      expect(File(path.join(gamesDirectory.path, '.downloads', '1127400.zip')).existsSync(), isFalse);
    });

    test('não instala um download que não bate com o SHA-256', () async {
      final zipBytes = _buildZip({'Jogo.exe': 'programa'});
      serveDownload(zipBytes);

      await expectLater(
        repository.install(_packageFor(zipBytes, sha256Override: 'outro'), onProgress: (_) {}),
        throwsA(isA<InstallationFailure>()),
      );
      expect(await repository.getInstalledGames(), isEmpty);
    });

    test('recusa um pacote sem o executável', () async {
      final zipBytes = _buildZip({'Outro.exe': 'programa'});
      serveDownload(zipBytes);

      await expectLater(
        repository.install(_packageFor(zipBytes), onProgress: (_) {}),
        throwsA(isA<InstallationFailure>()),
      );
      expect(await repository.getInstalledGames(), isEmpty);
    });

    test('recusa um executável fora da pasta do jogo, antes de baixar', () async {
      final zipBytes = _buildZip({'Jogo.exe': 'programa'});

      await expectLater(
        repository.install(_packageFor(zipBytes, executable: r'..\..\Windows\cmd.exe'), onProgress: (_) {}),
        throwsA(isA<InstallationFailure>()),
      );
      verifyNever(
        () => apiClient.downloadToFile(
          any(),
          any(),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );
    });

    test('um arquivo do zip não sai da pasta do jogo (zip slip)', () async {
      final zipBytes = _buildZip({'Jogo.exe': 'programa', '../../fora.txt': 'invasor'});
      serveDownload(zipBytes);

      try {
        await repository.install(_packageFor(zipBytes), onProgress: (_) {});
      } on AppException {
        // Recusar o pacote inteiro também protege.
      }
      expect(File(path.join(gamesDirectory.parent.path, 'fora.txt')).existsSync(), isFalse);
      expect(File(path.join(gamesDirectory.path, 'fora.txt')).existsSync(), isFalse);
    });

    test('o cancelamento chega como InstallationCancelled', () async {
      when(
        () => apiClient.downloadToFile(
          any(),
          any(),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(DioException(requestOptions: RequestOptions(), type: DioExceptionType.cancel));

      await expectLater(
        repository.install(_packageFor(_buildZip({'Jogo.exe': 'programa'})), onProgress: (_) {}),
        throwsA(isA<InstallationCancelled>()),
      );
    });

    test('a falha da API chega como a mensagem dela', () async {
      when(
        () => apiClient.downloadToFile(
          any(),
          any(),
          onReceiveProgress: any(named: 'onReceiveProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(const AppException(403, 'Compre o jogo para poder instalá-lo.'));

      await expectLater(
        repository.install(_packageFor(_buildZip({'Jogo.exe': 'programa'})), onProgress: (_) {}),
        throwsA(isA<AppException>().having((error) => error.status, 'status', 403)),
      );
    });
  });

  test('lê os instaladores da API e ignora os incompletos', () async {
    when(() => apiClient.request('/library/packages', authenticated: true)).thenAnswer(
      (_) async => [
        {'gameId': '1127400', 'version': '160.8', 'executable': 'Mindustry.exe', 'sizeInBytes': 100, 'sha256': 'ABC'},
        {'gameId': 'sem-sha', 'version': '1', 'executable': 'Jogo.exe', 'sizeInBytes': 10},
      ],
    );

    expect(await repository.getAvailablePackages(), [
      const GamePackage(
        gameId: '1127400',
        version: '160.8',
        executable: 'Mindustry.exe',
        sizeInBytes: 100,
        sha256: 'abc',
      ),
    ]);
  });

  test('desinstalar apaga a pasta do jogo', () async {
    final zipBytes = _buildZip({'Jogo.exe': 'programa'});
    serveDownload(zipBytes);
    await repository.install(_packageFor(zipBytes), onProgress: (_) {});

    await repository.uninstall('1127400');

    expect(Directory(path.join(gamesDirectory.path, '1127400')).existsSync(), isFalse);
    expect(await repository.getInstalledGames(), isEmpty);
  });

  test('abre o executável em um processo separado, na pasta do jogo', () async {
    final installedGame = InstalledGame(
      gameId: '1127400',
      version: '160.8',
      executablePath: path.join(gamesDirectory.path, '1127400', 'Jogo.exe'),
    );

    await repository.launch(installedGame);

    expect(startedProcesses, [
      (
        executable: installedGame.executablePath,
        workingDirectory: path.join(gamesDirectory.path, '1127400'),
        mode: ProcessStartMode.detached,
      ),
    ]);
  });
}
