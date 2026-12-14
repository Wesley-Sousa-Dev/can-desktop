import '../entities/game.dart';
import '../entities/genre.dart';

/// Catálogo da loja. As implementações lançam AppException quando a API falha.
abstract interface class GameRepository {
  /// As melhores ofertas do momento, na ordem de relevância da CheapShark.
  Future<List<GameShowcase>> getStoreCatalog();

  Future<List<GameShowcase>> getShowcasesByGenre(GenreId genreId);

  /// Busca pelo nome, incluindo jogos sem promoção.
  Future<List<GameShowcase>> searchCatalog(String searchTerm, {required int limit});

  /// Nulo quando o jogo não existe.
  Future<GameDetails?> getGameDetails(String gameId);

  /// Jogos das coleções, na mesma ordem dos ids. Ids que a loja não acha ficam de fora.
  Future<List<GameShowcase>> getGamesByIds(List<String> gameIds);
}

/// Gêneros que a loja reconhece. Não dependem da API.
abstract interface class GenreRepository {
  List<Genre> getGenres();

  Genre? findGenre(String genreSlug);
}
