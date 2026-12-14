import 'package:bloc_test/bloc_test.dart';
import 'package:can_desktop/core/errors/app_exception.dart';
import 'package:can_desktop/domain/entities/game_installation.dart';
import 'package:can_desktop/domain/repositories/game_installation_repository.dart';
import 'package:can_desktop/domain/usecases/installation_usecases.dart';
import 'package:can_desktop/presentation/state/installations/game_installations_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockInstallationRepository extends Mock implements GameInstallationRepository {}

const _mindustry = GamePackage(
  gameId: '1127400',
  version: '160.8',
  executable: 'Mindustry.exe',
  sizeInBytes: 1000,
  sha256: 'abc',
);
const _installedMindustry = InstalledGame(
  gameId: '1127400',
  version: '160.8',
  executablePath: r'C:\Jogos\1127400\Mindustry.exe',
);

void main() {
  late _MockInstallationRepository repository;

  setUpAll(() {
    registerFallbackValue(_mindustry);
    registerFallbackValue(_installedMindustry);
  });

  setUp(() {
    repository = _MockInstallationRepository();
    when(() => repository.getAvailablePackages()).thenAnswer((_) async => [_mindustry]);
    when(() => repository.getInstalledGames()).thenAnswer((_) async => {});
  });

  GameInstallationsCubit buildCubit() => GameInstallationsCubit(
    getGamePackages: GetGamePackages(repository),
    getInstalledGames: GetInstalledGames(repository),
    installGame: InstallGame(repository),
    cancelGameInstallation: CancelGameInstallation(repository),
    uninstallGame: UninstallGame(repository),
    launchInstalledGame: LaunchInstalledGame(repository),
  );

  test('antes da resposta da API, a biblioteca mostra que está verificando', () {
    expect(buildCubit().state.statusOf('1127400'), isA<CheckingInstallation>());
  });

  test('sem instalador, o jogo fica indisponível, e não com um "Jogar" que não abre nada', () async {
    final cubit = buildCubit();
    await cubit.load();

    expect(
      cubit.state.statusOf('outro-jogo'),
      isA<InstallationUnavailable>().having((status) => status.isLoadFailure, 'falha da API', isFalse),
    );
    expect(cubit.state.statusOf('1127400'), isA<ReadyToInstall>());
  });

  test('se a API não responde, o jogo pede "Tentar de novo", mas o instalado continua abrindo', () async {
    when(() => repository.getAvailablePackages()).thenThrow(const AppException(0, 'Sem conexão.'));
    when(() => repository.getInstalledGames()).thenAnswer((_) async => {'1127400': _installedMindustry});
    final cubit = buildCubit();

    await cubit.load();

    expect(
      cubit.state.statusOf('outro-jogo'),
      isA<InstallationUnavailable>().having((status) => status.isLoadFailure, 'falha da API', isTrue),
    );
    expect(cubit.state.statusOf('1127400'), isA<Installed>());
  });

  test('uma falha da API mantém os instaladores que já tinham vindo', () async {
    final cubit = buildCubit();
    await cubit.load();
    when(() => repository.getAvailablePackages()).thenThrow(const AppException(0, 'Sem conexão.'));

    await cubit.load();

    expect(cubit.state.packages, {'1127400': _mindustry});
  });

  test('instala mostrando o andamento, sem repetir o mesmo percentual', () async {
    when(() => repository.install(any(), onProgress: any(named: 'onProgress'))).thenAnswer((invocation) async {
      final onProgress = invocation.namedArguments[#onProgress] as void Function(InstallProgress);
      onProgress(const InstallProgress(InstallStage.downloading, fraction: 0.501));
      onProgress(const InstallProgress(InstallStage.downloading, fraction: 0.509));
      onProgress(const InstallProgress(InstallStage.extracting));
      return _installedMindustry;
    });
    final cubit = buildCubit();
    await cubit.load();
    final statuses = <GameInstallationStatus>[];
    final subscription = cubit.stream.listen((state) => statuses.add(state.statusOf('1127400')));

    final outcome = await cubit.install('1127400');
    // O stream entrega um estado por microtask: espera todos chegarem.
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(outcome, InstallOutcome.installed);
    expect(cubit.state.statusOf('1127400'), isA<Installed>());
    final progresses = [
      for (final status in statuses)
        if (status is Installing) status.progress,
    ];
    expect(progresses, [
      const InstallProgress.starting(),
      const InstallProgress(InstallStage.downloading, fraction: 0.501),
      const InstallProgress(InstallStage.extracting),
    ]);
  });

  test('uma falha volta para o "Instalar", com o motivo', () async {
    when(
      () => repository.install(any(), onProgress: any(named: 'onProgress')),
    ).thenThrow(const InstallationFailure('O download chegou incompleto.'));
    final cubit = buildCubit();
    await cubit.load();

    final outcome = await cubit.install('1127400');

    expect(outcome, InstallOutcome.failed);
    final status = cubit.state.statusOf('1127400');
    expect(status, isA<ReadyToInstall>().having((s) => s.failureMessage, 'motivo', 'O download chegou incompleto.'));
  });

  test('cancelar volta para o "Instalar" sem mostrar erro', () async {
    when(
      () => repository.install(any(), onProgress: any(named: 'onProgress')),
    ).thenThrow(const InstallationCancelled());
    final cubit = buildCubit();
    await cubit.load();

    final outcome = await cubit.install('1127400');

    expect(outcome, InstallOutcome.cancelled);
    expect(cubit.state.statusOf('1127400'), isA<ReadyToInstall>().having((s) => s.failureMessage, 'motivo', isNull));
  });

  blocTest<GameInstallationsCubit, GameInstallationsState>(
    'desinstalar tira o jogo dos instalados',
    setUp: () {
      when(() => repository.getInstalledGames()).thenAnswer((_) async => {'1127400': _installedMindustry});
      when(() => repository.uninstall('1127400')).thenAnswer((_) async {});
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.load();
      await cubit.uninstall('1127400');
    },
    verify: (cubit) => expect(cubit.state.statusOf('1127400'), isA<ReadyToInstall>()),
  );

  test('jogar abre o executável instalado', () async {
    when(() => repository.getInstalledGames()).thenAnswer((_) async => {'1127400': _installedMindustry});
    when(() => repository.launch(any())).thenAnswer((_) async {});
    final cubit = buildCubit();
    await cubit.load();

    await cubit.launch('1127400');

    verify(() => repository.launch(_installedMindustry)).called(1);
  });

  test('sair da conta tira os instaladores, mas não os jogos instalados', () async {
    when(() => repository.getInstalledGames()).thenAnswer((_) async => {'1127400': _installedMindustry});
    final cubit = buildCubit();
    await cubit.load();

    cubit.reset();

    expect(cubit.state.packages, isEmpty);
    expect(cubit.state.installedGames, {'1127400': _installedMindustry});
  });
}
