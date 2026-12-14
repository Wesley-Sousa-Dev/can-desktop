import '../entities/game_installation.dart';
import '../repositories/game_installation_repository.dart';

// Instalação dos jogos comprados: GET /library/packages lista os instaladores e
// GET /library/:id/package entrega o pacote. O resto acontece neste computador.

class GetGamePackages {
  const GetGamePackages(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  Future<List<GamePackage>> call() => _installationRepository.getAvailablePackages();
}

class GetInstalledGames {
  const GetInstalledGames(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  Future<Map<String, InstalledGame>> call() => _installationRepository.getInstalledGames();
}

class InstallGame {
  const InstallGame(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  Future<InstalledGame> call(GamePackage gamePackage, {required void Function(InstallProgress) onProgress}) {
    return _installationRepository.install(gamePackage, onProgress: onProgress);
  }
}

class CancelGameInstallation {
  const CancelGameInstallation(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  void call(String gameId) => _installationRepository.cancelInstallation(gameId);
}

class UninstallGame {
  const UninstallGame(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  Future<void> call(String gameId) => _installationRepository.uninstall(gameId);
}

class LaunchInstalledGame {
  const LaunchInstalledGame(this._installationRepository);

  final GameInstallationRepository _installationRepository;

  Future<void> call(InstalledGame installedGame) => _installationRepository.launch(installedGame);
}
