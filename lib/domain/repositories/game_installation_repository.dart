import '../entities/game_installation.dart';

/// Instalação dos jogos da biblioteca neste computador: baixa o pacote da API,
/// confere, extrai na pasta de jogos da Can e abre o executável.
///
/// Lança AppException com a mensagem pronta para a pessoa ler, e
/// InstallationCancelled quando a pessoa cancela a instalação.
abstract interface class GameInstallationRepository {
  /// Instaladores dos jogos que a pessoa comprou.
  Future<List<GamePackage>> getAvailablePackages();

  /// Jogos instalados neste computador, pelo id do jogo.
  Future<Map<String, InstalledGame>> getInstalledGames();

  /// Baixa, confere e extrai o pacote. Uma instalação anterior do mesmo jogo é substituída.
  Future<InstalledGame> install(GamePackage gamePackage, {required void Function(InstallProgress) onProgress});

  /// Interrompe o download em andamento do jogo, se houver um.
  void cancelInstallation(String gameId);

  Future<void> uninstall(String gameId);

  /// Abre o jogo em um processo próprio: a Can continua aberta.
  Future<void> launch(InstalledGame installedGame);
}
