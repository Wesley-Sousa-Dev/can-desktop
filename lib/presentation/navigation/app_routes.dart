import '../../core/navigation/safe_redirect.dart';
import '../../domain/entities/genre.dart';

/// Endereços das telas. São os mesmos caminhos do site, então um link copiado
/// da web (como /games/48000) leva à mesma tela no app.
abstract final class AppRoutes {
  static const String store = '/';
  static const String search = '/search';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String profile = '/profile';
  static const String wishlist = '/wishlist';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String library = '/library';

  static String game(String gameId) => '/games/$gameId';

  static String genre(GenreId genreId) => '/genres/${genreId.apiValue}';

  /// Seção da loja para os atalhos da barra (Destaques, Ofertas...).
  static String storeSection(StoreSection section) => '$store?section=${section.name}';

  static String searchFor({String searchTerm = '', List<GenreId> genreIds = const []}) {
    final query = <String, String>{
      if (searchTerm.trim().isNotEmpty) 'q': searchTerm.trim(),
      if (genreIds.isNotEmpty) 'genre': genreIds.map((genreId) => genreId.apiValue).join(','),
    };
    return query.isEmpty ? search : Uri(path: search, queryParameters: query).toString();
  }

  /// Entrar e voltar para [redirectTo] depois.
  static String loginThenReturnTo(String? redirectTo) => withRedirect(login, redirectTo);

  static String signupThenReturnTo(String? redirectTo) => withRedirect(signup, redirectTo);

  /// Perfil com a mensagem de boas-vindas de quem acabou de criar a conta.
  static const String profileWelcome = '$profile?welcome=true';
}

/// Seções da loja que a barra da loja alcança.
enum StoreSection { featured, specialOffers, genres, catalog }
