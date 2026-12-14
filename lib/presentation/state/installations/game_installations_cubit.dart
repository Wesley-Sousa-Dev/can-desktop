import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/game_installation.dart';
import '../../../domain/usecases/installation_usecases.dart';

/// Situação de um jogo da biblioteca neste computador.
sealed class GameInstallationStatus {
  const GameInstallationStatus();
}

/// Os instaladores ainda estão vindo da API.
class CheckingInstallation extends GameInstallationStatus {
  const CheckingInstallation();
}

/// Sem instalador para o jogo: a API não respondeu ([isLoadFailure]) ou não
/// tem o pacote dele.
class InstallationUnavailable extends GameInstallationStatus {
  const InstallationUnavailable({required this.isLoadFailure});

  final bool isLoadFailure;
}

/// Tem instalador e ainda não está instalado. [failureMessage] diz por que a
/// última tentativa não deu certo.
class ReadyToInstall extends GameInstallationStatus {
  const ReadyToInstall(this.gamePackage, {this.failureMessage});

  final GamePackage gamePackage;
  final String? failureMessage;
}

class Installing extends GameInstallationStatus {
  const Installing(this.progress);

  final InstallProgress progress;
}

class Installed extends GameInstallationStatus {
  const Installed(this.installedGame);

  final InstalledGame installedGame;
}

enum InstallOutcome { installed, cancelled, failed }

/// Como foi a última busca dos instaladores na API.
enum PackagesLoad { notLoaded, loading, loaded, failed }

class GameInstallationsState extends Equatable {
  const GameInstallationsState({
    this.packagesLoad = PackagesLoad.notLoaded,
    this.packages = const {},
    this.installedGames = const {},
    this.activeInstallations = const {},
    this.failures = const {},
  });

  final PackagesLoad packagesLoad;
  final Map<String, GamePackage> packages;
  final Map<String, InstalledGame> installedGames;
  final Map<String, InstallProgress> activeInstallations;
  final Map<String, String> failures;

  // Um jogo instalado abre mesmo sem a API: os arquivos estão no computador.
  GameInstallationStatus statusOf(String gameId) {
    if (activeInstallations[gameId] case final progress?) {
      return Installing(progress);
    }
    if (installedGames[gameId] case final installedGame?) {
      return Installed(installedGame);
    }
    if (packages[gameId] case final gamePackage?) {
      return ReadyToInstall(gamePackage, failureMessage: failures[gameId]);
    }
    return switch (packagesLoad) {
      PackagesLoad.notLoaded || PackagesLoad.loading => const CheckingInstallation(),
      PackagesLoad.failed => const InstallationUnavailable(isLoadFailure: true),
      PackagesLoad.loaded => const InstallationUnavailable(isLoadFailure: false),
    };
  }

  GameInstallationsState copyWith({
    PackagesLoad? packagesLoad,
    Map<String, GamePackage>? packages,
    Map<String, InstalledGame>? installedGames,
    Map<String, InstallProgress>? activeInstallations,
    Map<String, String>? failures,
  }) {
    return GameInstallationsState(
      packagesLoad: packagesLoad ?? this.packagesLoad,
      packages: packages ?? this.packages,
      installedGames: installedGames ?? this.installedGames,
      activeInstallations: activeInstallations ?? this.activeInstallations,
      failures: failures ?? this.failures,
    );
  }

  @override
  List<Object?> get props => [packagesLoad, packages, installedGames, activeInstallations, failures];
}

Map<String, T> _without<T>(Map<String, T> map, String key) => {...map}..remove(key);

/// Instalações dos jogos da biblioteca. É global, e não da tela: um download
/// continua quando a pessoa sai da biblioteca.
class GameInstallationsCubit extends Cubit<GameInstallationsState> {
  GameInstallationsCubit({
    required this._getGamePackages,
    required this._getInstalledGames,
    required this._installGame,
    required this._cancelGameInstallation,
    required this._uninstallGame,
    required this._launchInstalledGame,
  }) : super(const GameInstallationsState());

  final GetGamePackages _getGamePackages;
  final GetInstalledGames _getInstalledGames;
  final InstallGame _installGame;
  final CancelGameInstallation _cancelGameInstallation;
  final UninstallGame _uninstallGame;
  final LaunchInstalledGame _launchInstalledGame;

  /// Busca os instaladores na API e o que já está instalado. Uma falha da API
  /// não impede a biblioteca de abrir: os jogos instalados continuam abrindo,
  /// e os outros mostram o "Tentar de novo".
  Future<void> load() async {
    emit(state.copyWith(packagesLoad: PackagesLoad.loading));
    Map<String, InstalledGame> installedGames;
    try {
      installedGames = await _getInstalledGames();
    } on Object {
      installedGames = state.installedGames;
    }
    Map<String, GamePackage> packages;
    PackagesLoad packagesLoad;
    try {
      packages = {for (final gamePackage in await _getGamePackages()) gamePackage.gameId: gamePackage};
      packagesLoad = PackagesLoad.loaded;
    } on AppException {
      packages = state.packages;
      packagesLoad = PackagesLoad.failed;
    }
    if (!isClosed) {
      emit(state.copyWith(packagesLoad: packagesLoad, packages: packages, installedGames: installedGames));
    }
  }

  /// Ao sair da conta, os instaladores somem; os jogos continuam no disco.
  void reset() => emit(state.copyWith(packagesLoad: PackagesLoad.notLoaded, packages: const {}, failures: const {}));

  Future<InstallOutcome> install(String gameId) async {
    final gamePackage = state.packages[gameId];
    if (gamePackage == null || state.activeInstallations.containsKey(gameId)) {
      return InstallOutcome.failed;
    }
    emit(
      state.copyWith(
        activeInstallations: {...state.activeInstallations, gameId: const InstallProgress.starting()},
        failures: _without(state.failures, gameId),
      ),
    );
    try {
      final installedGame = await _installGame(
        gamePackage,
        onProgress: (progress) => _updateProgress(gameId, progress),
      );
      emit(
        state.copyWith(
          installedGames: {...state.installedGames, gameId: installedGame},
          activeInstallations: _without(state.activeInstallations, gameId),
        ),
      );
      return InstallOutcome.installed;
    } on InstallationCancelled {
      emit(state.copyWith(activeInstallations: _without(state.activeInstallations, gameId)));
      return InstallOutcome.cancelled;
    } on Object catch (error) {
      emit(
        state.copyWith(
          activeInstallations: _without(state.activeInstallations, gameId),
          failures: {
            ...state.failures,
            gameId: AppException.describe(error, fallback: 'Tente instalar de novo.'),
          },
        ),
      );
      return InstallOutcome.failed;
    }
  }

  // O download avisa a cada pedaço recebido: a tela só muda quando o
  // percentual inteiro muda, para não redesenhar milhares de vezes.
  void _updateProgress(String gameId, InstallProgress progress) {
    final current = state.activeInstallations[gameId];
    if (current == null || isClosed) {
      return;
    }
    int? percentOf(InstallProgress value) => value.fraction == null ? null : (value.fraction! * 100).floor();
    if (current.stage == progress.stage && percentOf(current) == percentOf(progress)) {
      return;
    }
    emit(state.copyWith(activeInstallations: {...state.activeInstallations, gameId: progress}));
  }

  void cancel(String gameId) => _cancelGameInstallation(gameId);

  Future<void> uninstall(String gameId) async {
    await _uninstallGame(gameId);
    emit(state.copyWith(installedGames: _without(state.installedGames, gameId)));
  }

  /// Abre o jogo instalado. Se ele não abrir, a lista de instalados é
  /// conferida de novo: talvez os arquivos tenham sido apagados por fora.
  Future<void> launch(String gameId) async {
    final installedGame = state.installedGames[gameId];
    if (installedGame == null) {
      throw const InstallationFailure('Este jogo não está instalado.');
    }
    try {
      await _launchInstalledGame(installedGame);
    } on Object {
      await load();
      rethrow;
    }
  }
}
