import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/safe_redirect.dart';
import '../../domain/entities/genre.dart';
import '../../domain/usecases/catalog_usecases.dart';
import '../../presentation/navigation/app_routes.dart';
import '../../presentation/pages/auth/login_page.dart';
import '../../presentation/pages/auth/signup_page.dart';
import '../../presentation/pages/cart/cart_page.dart';
import '../../presentation/pages/checkout/checkout_page.dart';
import '../../presentation/pages/game/game_page.dart';
import '../../presentation/pages/genre/genre_page.dart';
import '../../presentation/pages/library/library_page.dart';
import '../../presentation/pages/profile/profile_page.dart';
import '../../presentation/pages/search/search_page.dart';
import '../../presentation/pages/store/store_page.dart';
import '../../presentation/pages/wishlist/wishlist_page.dart';
import '../../presentation/state/catalog/page_data_cubit.dart';
import '../../presentation/state/catalog/search_cubits.dart';
import '../../presentation/widgets/shell/app_shell.dart';
import '../../presentation/widgets/ui/page_states.dart';
import '../di/service_locator.dart';

/// Troca de tela com um esmaecimento curto, desligado para quem pediu menos movimento.
Page<void> _buildPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    // A chave inclui os parâmetros: abrir outro jogo ou outra busca cria a tela do zero.
    key: ValueKey(state.uri.toString()),
    child: child,
    transitionDuration: const Duration(milliseconds: 150),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

StoreSection? _parseStoreSection(String? value) {
  for (final section in StoreSection.values) {
    if (section.name == value) {
      return section;
    }
  }
  return null;
}

/// "?genre=rpg,adventure" vira a lista de gêneros marcados. Ids que não existem são ignorados.
List<GenreId> _parseGenreIds(String? value) {
  if (value == null || value.isEmpty) {
    return const [];
  }
  return [for (final genreId in value.split(',')) ?GenreId.fromSlug(genreId)];
}

/// As rotas da Can, com os mesmos caminhos do site. Cada rota monta o estado
/// da tela com os casos de uso vindos da raiz de composição.
/// [initialLocation] só muda nos testes, que abrem o app direto numa tela.
GoRouter createAppRouter({String initialLocation = AppRoutes.store}) {
  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => AppShell(currentPath: state.uri.path, child: const NotFoundView()),
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(currentPath: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.store,
            pageBuilder: (context, state) => _buildPage(
              state,
              BlocProvider(
                create: (_) => PageDataCubit<StoreShowcase>(serviceLocator<GetStoreShowcase>().call)..load(),
                child: StorePage(initialSection: _parseStoreSection(state.uri.queryParameters['section'])),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.search,
            pageBuilder: (context, state) => _buildPage(
              state,
              BlocProvider(
                create: (_) => SearchCubit(
                  serviceLocator<SearchStoreCatalog>(),
                  initialSearchTerm: state.uri.queryParameters['q'] ?? '',
                  initialGenreIds: _parseGenreIds(state.uri.queryParameters['genre']),
                ),
                child: const SearchPage(),
              ),
            ),
          ),
          GoRoute(
            path: '/genres/:genreId',
            pageBuilder: (context, state) {
              final genreId = state.pathParameters['genreId']!;
              return _buildPage(
                state,
                BlocProvider(
                  create: (_) => PageDataCubit<GenreCatalog>(() => serviceLocator<GetGenreCatalog>()(genreId))..load(),
                  child: const GenrePage(),
                ),
              );
            },
          ),
          GoRoute(
            path: '/games/:gameId',
            pageBuilder: (context, state) {
              final gameId = state.pathParameters['gameId']!;
              return _buildPage(
                state,
                BlocProvider(
                  create: (_) => PageDataCubit<GamePageData>(() => serviceLocator<GetGamePage>()(gameId))..load(),
                  child: const GamePage(),
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.login,
            // "?redirectTo=/checkout" chega da compra: depois de entrar, a pessoa volta para lá.
            pageBuilder: (context, state) =>
                _buildPage(state, LoginPage(redirectTo: getSafeRedirectPath(state.uri.queryParameters['redirectTo']))),
          ),
          GoRoute(
            path: AppRoutes.signup,
            pageBuilder: (context, state) =>
                _buildPage(state, SignupPage(redirectTo: getSafeRedirectPath(state.uri.queryParameters['redirectTo']))),
          ),
          GoRoute(
            path: AppRoutes.profile,
            // "?welcome=true" chega do cadastro e mostra a mensagem de boas-vindas.
            pageBuilder: (context, state) =>
                _buildPage(state, ProfilePage(isNewAccount: state.uri.queryParameters['welcome'] == 'true')),
          ),
          GoRoute(path: AppRoutes.wishlist, pageBuilder: (context, state) => _buildPage(state, const WishlistPage())),
          GoRoute(path: AppRoutes.cart, pageBuilder: (context, state) => _buildPage(state, const CartPage())),
          GoRoute(path: AppRoutes.checkout, pageBuilder: (context, state) => _buildPage(state, const CheckoutPage())),
          GoRoute(path: AppRoutes.library, pageBuilder: (context, state) => _buildPage(state, const LibraryPage())),
        ],
      ),
    ],
  );
}
