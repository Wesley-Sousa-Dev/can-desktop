import 'package:equatable/equatable.dart';

import '../../core/errors/app_exception.dart';

/// Instalador de um jogo da biblioteca, como a API descreve
/// (GET /library/packages). Só jogos comprados têm instalador.
class GamePackage extends Equatable {
  const GamePackage({
    required this.gameId,
    required this.version,
    required this.executable,
    required this.sizeInBytes,
    required this.sha256,
  });

  final String gameId;
  final String version;

  /// Programa que abre o jogo, relativo à pasta da instalação (ex.: Mindustry.exe).
  final String executable;
  final int sizeInBytes;

  /// Impressão digital do pacote: o download só é instalado se bater com ela.
  final String sha256;

  @override
  List<Object?> get props => [gameId, version, executable, sizeInBytes, sha256];
}

/// Jogo instalado neste computador, pronto para abrir.
class InstalledGame extends Equatable {
  const InstalledGame({required this.gameId, required this.version, required this.executablePath});

  final String gameId;
  final String version;
  final String executablePath;

  @override
  List<Object?> get props => [gameId, version, executablePath];
}

/// Etapas de uma instalação, na ordem em que acontecem.
enum InstallStage {
  downloading,

  /// Confere o SHA-256 do download antes de extrair.
  verifying,
  extracting,
}

/// Andamento de uma instalação. [fraction] vai de 0 a 1 e é nula quando não
/// dá para medir (conferir e extrair).
class InstallProgress extends Equatable {
  const InstallProgress(this.stage, {this.fraction});

  const InstallProgress.starting() : this(InstallStage.downloading, fraction: 0);

  final InstallStage stage;
  final double? fraction;

  @override
  List<Object?> get props => [stage, fraction];
}

/// A pessoa cancelou a instalação: não é um erro para mostrar.
class InstallationCancelled implements Exception {
  const InstallationCancelled();
}

/// Falha no próprio computador (disco cheio, arquivo em uso, pacote
/// corrompido), e não na conversa com a API. Por isso o status é -1.
class InstallationFailure extends AppException {
  const InstallationFailure(String message) : super(-1, message);
}
