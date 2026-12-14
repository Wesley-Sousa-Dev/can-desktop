import 'package:get_it/get_it.dart';

import '../../data/datasources/can_api_client.dart';
import '../../data/datasources/session_token_store.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/collection_repository_impl.dart';
import '../../data/repositories/game_installation_repository_impl.dart';
import '../../data/repositories/game_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/collection_repository.dart';
import '../../domain/repositories/game_installation_repository.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../../domain/usecases/catalog_usecases.dart';
import '../../domain/usecases/collection_usecases.dart';
import '../../domain/usecases/installation_usecases.dart';
import '../../presentation/platform/desktop_window.dart';
import '../../presentation/state/collections/collection_cubits.dart';
import '../../presentation/state/installations/game_installations_cubit.dart';
import '../../presentation/state/session/session_cubit.dart';
import '../window/window_manager_desktop_window.dart';

/// Raiz de composição: o único lugar que conhece as implementações concretas.
/// Cada camada recebe as dependências pelo construtor, como abstrações, e
/// nenhuma classe do domínio ou da apresentação chama o GetIt.
final GetIt serviceLocator = GetIt.instance;

Future<void> configureDependencies({DesktopWindow? desktopWindow}) async {
  // ---------- Dados ----------
  final tokenStore = SessionTokenStore(SecureSessionTokenStorage());
  await tokenStore.load();
  serviceLocator
    ..registerSingleton<SessionTokenStore>(tokenStore)
    ..registerSingleton<CanApiClient>(CanApiClient(tokenStore))
    ..registerLazySingleton<GameRepository>(() => GameRepositoryImpl(serviceLocator()))
    ..registerLazySingleton<GenreRepository>(() => const GenreRepositoryImpl())
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(serviceLocator(), serviceLocator()))
    ..registerLazySingleton<CollectionRepository>(() => CollectionRepositoryImpl(serviceLocator()))
    ..registerLazySingleton<OrderRepository>(() => OrderRepositoryImpl(serviceLocator()))
    ..registerLazySingleton<GameInstallationRepository>(
      () => GameInstallationRepositoryImpl(serviceLocator(), gamesDirectory: resolveDefaultGamesDirectory()),
    );

  registerDomainAndPresentation(desktopWindow: desktopWindow ?? WindowManagerDesktopWindow());
}

/// Casos de uso, estado global e janela. Fica separado da camada de dados para
/// os testes registrarem repositórios falsos e montarem o app inteiro com eles.
void registerDomainAndPresentation({required DesktopWindow desktopWindow}) {
  // ---------- Domínio: casos de uso ----------
  serviceLocator
    ..registerFactory(() => GetStoreShowcase(serviceLocator(), serviceLocator()))
    ..registerFactory(() => GetGenreCatalog(serviceLocator(), serviceLocator()))
    ..registerFactory(() => GetGenres(serviceLocator()))
    ..registerFactory(() => SearchStoreCatalog(serviceLocator()))
    ..registerFactory(() => SuggestStoreGames(serviceLocator()))
    ..registerFactory(() => GetGamePage(serviceLocator()))
    ..registerFactory(() => GetGamesByIds(serviceLocator()))
    ..registerFactory(() => RestoreSession(serviceLocator()))
    ..registerFactory(() => SignIn(serviceLocator()))
    ..registerFactory(() => RegisterAccount(serviceLocator(), serviceLocator()))
    ..registerFactory(() => SignOut(serviceLocator()))
    ..registerFactory(() => UpdateProfile(serviceLocator()))
    ..registerFactory(() => DeleteAccount(serviceLocator()))
    ..registerFactory(() => WatchSessionExpirations(serviceLocator()))
    ..registerFactory(() => EndLocalSession(serviceLocator()))
    ..registerFactory(() => GetCollectionEntries(serviceLocator()))
    ..registerFactory(() => AddGameToCollection(serviceLocator()))
    ..registerFactory(() => RemoveGameFromCollection(serviceLocator()))
    ..registerFactory(() => MoveWishlistGame(serviceLocator()))
    ..registerFactory(() => LaunchGame(serviceLocator()))
    ..registerFactory(() => PlaceOrder(serviceLocator()))
    ..registerFactory(() => GetGamePackages(serviceLocator()))
    ..registerFactory(() => GetInstalledGames(serviceLocator()))
    ..registerFactory(() => InstallGame(serviceLocator()))
    ..registerFactory(() => CancelGameInstallation(serviceLocator()))
    ..registerFactory(() => UninstallGame(serviceLocator()))
    ..registerFactory(() => LaunchInstalledGame(serviceLocator()));

  // ---------- Apresentação: estado global e janela ----------
  serviceLocator
    ..registerLazySingleton(
      () => SessionCubit(
        restoreSession: serviceLocator(),
        signIn: serviceLocator(),
        registerAccount: serviceLocator(),
        signOut: serviceLocator(),
        updateProfile: serviceLocator(),
        deleteAccount: serviceLocator(),
        watchSessionExpirations: serviceLocator(),
        endLocalSession: serviceLocator(),
      ),
    )
    ..registerLazySingleton(() => CartCubit(serviceLocator(), serviceLocator(), serviceLocator()))
    ..registerLazySingleton(() => WishlistCubit(serviceLocator(), serviceLocator(), serviceLocator(), serviceLocator()))
    ..registerLazySingleton(() => LibraryCubit(serviceLocator(), serviceLocator()))
    ..registerLazySingleton(
      () => GameInstallationsCubit(
        getGamePackages: serviceLocator(),
        getInstalledGames: serviceLocator(),
        installGame: serviceLocator(),
        cancelGameInstallation: serviceLocator(),
        uninstallGame: serviceLocator(),
        launchInstalledGame: serviceLocator(),
      ),
    )
    ..registerSingleton<DesktopWindow>(desktopWindow);
}
