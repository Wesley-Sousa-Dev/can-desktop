import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../domain/usecases/catalog_usecases.dart';
import '../domain/usecases/collection_usecases.dart';
import '../presentation/navigation/app_routes.dart';
import '../presentation/navigation/navigation_history.dart';
import '../presentation/navigation/shell_services.dart';
import '../presentation/navigation/window_title_controller.dart';
import '../presentation/platform/desktop_window.dart';
import '../presentation/state/collections/collection_cubits.dart';
import '../presentation/state/collections/collection_games_cubit.dart';
import '../presentation/state/installations/game_installations_cubit.dart';
import '../presentation/state/session/session_cubit.dart';
import '../presentation/theme/app_theme.dart';
import 'di/service_locator.dart';
import 'router/app_router.dart';

class CanApp extends StatefulWidget {
  const CanApp({super.key, this.initialLocation = AppRoutes.store});

  /// Tela em que o app abre. Só muda nos testes.
  final String initialLocation;

  @override
  State<CanApp> createState() => _CanAppState();
}

class _CanAppState extends State<CanApp> {
  late final GoRouter _router = createAppRouter(initialLocation: widget.initialLocation);
  late final NavigationHistory _navigationHistory = NavigationHistory(_router);
  late final WindowTitleController _windowTitleController = WindowTitleController(serviceLocator<DesktopWindow>());

  @override
  void initState() {
    super.initState();
    // Confirma a sessão guardada da última vez que o app foi aberto (GET /users/me).
    serviceLocator<SessionCubit>().restore();
  }

  @override
  void dispose() {
    _navigationHistory.dispose();
    _windowTitleController.dispose();
    _router.dispose();
    super.dispose();
  }

  CollectionGamesCubit _createCollectionGamesCubit(CollectionCubit collection) {
    return CollectionGamesCubit(
      sessionCubit: serviceLocator<SessionCubit>(),
      collectionCubit: collection,
      getGamesByIds: serviceLocator<GetGamesByIds>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<DesktopWindow>.value(value: serviceLocator<DesktopWindow>()),
        RepositoryProvider<SuggestStoreGames>(create: (_) => serviceLocator<SuggestStoreGames>()),
        RepositoryProvider<PlaceOrder>(create: (_) => serviceLocator<PlaceOrder>()),
        RepositoryProvider<CreateCollectionGamesCubit>.value(value: _createCollectionGamesCubit),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: serviceLocator<SessionCubit>()),
          BlocProvider<CartCubit>.value(value: serviceLocator<CartCubit>()),
          BlocProvider<WishlistCubit>.value(value: serviceLocator<WishlistCubit>()),
          BlocProvider<LibraryCubit>.value(value: serviceLocator<LibraryCubit>()),
          BlocProvider<GameInstallationsCubit>.value(value: serviceLocator<GameInstallationsCubit>()),
        ],
        child: _SessionCollectionsSync(
          child: ShellServices(
            navigationHistory: _navigationHistory,
            windowTitleController: _windowTitleController,
            child: MaterialApp.router(
              title: AppConfig.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.dark,
              locale: const Locale('pt', 'BR'),
              supportedLocales: const [Locale('pt', 'BR')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}

/// Carrinho, lista de desejos e biblioteca pertencem à conta: são buscados
/// quando a pessoa entra e esvaziados quando ela sai.
class _SessionCollectionsSync extends StatelessWidget {
  const _SessionCollectionsSync({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (previous, current) => previous.runtimeType != current.runtimeType,
      listener: (context, session) {
        final collections = <CollectionCubit>[
          context.read<CartCubit>(),
          context.read<WishlistCubit>(),
          context.read<LibraryCubit>(),
        ];
        for (final collection in collections) {
          switch (session) {
            case SessionSignedIn():
              collection.reload();
            case SessionSignedOut():
              collection.reset();
            case SessionLoading():
              break;
          }
        }
        // Os instaladores são da conta; a biblioteca os busca quando abre.
        if (session is SessionSignedOut) {
          context.read<GameInstallationsCubit>().reset();
        }
      },
      child: child,
    );
  }
}
