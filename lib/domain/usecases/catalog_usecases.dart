import '../entities/game.dart';
import '../entities/genre.dart';
import '../repositories/game_repository.dart';
import '../rules/catalog_rules.dart';
import '../rules/game_availability.dart';

// Casos de uso do catálogo. Cada classe faz uma coisa só e recebe os
// repositórios pelo construtor, então dá para testar trocando a API por um falso.

/// Tudo o que a tela da loja mostra, montado a partir de uma chamada só (GET /games).
class StoreShowcase {
  const StoreShowcase({
    required this.featuredGames,
    required this.specialOffers,
    required this.genres,
    required this.recommendedGames,
    required this.budgetGames,
    required this.midRangeGames,
  });

  final List<GameShowcase> featuredGames;
  final List<GameShowcase> specialOffers;
  final List<Genre> genres;
  final List<GameShowcase> recommendedGames;
  final List<GameShowcase> budgetGames;
  final List<GameShowcase> midRangeGames;
}

class GetStoreShowcase {
  const GetStoreShowcase(this._gameRepository, this._genreRepository);

  final GameRepository _gameRepository;
  final GenreRepository _genreRepository;

  Future<StoreShowcase> call() async {
    final catalog = await _gameRepository.getStoreCatalog();
    final featuredGames = selectFeaturedGames(catalog);
    return StoreShowcase(
      featuredGames: featuredGames,
      specialOffers: selectSpecialOffers(catalog, featuredGames),
      genres: _genreRepository.getGenres(),
      recommendedGames: selectRecommendedGames(catalog, featuredGames),
      budgetGames: selectBudgetGames(catalog),
      midRangeGames: selectMidRangeGames(catalog),
    );
  }
}

class GenreCatalog {
  const GenreCatalog({required this.genre, required this.allGenres, required this.games, required this.popularTitles});

  final Genre genre;
  final List<Genre> allGenres;
  final List<GameShowcase> games;
  final List<GameShowcase> popularTitles;
}

class GetGenreCatalog {
  const GetGenreCatalog(this._gameRepository, this._genreRepository);

  final GameRepository _gameRepository;
  final GenreRepository _genreRepository;

  /// Nulo quando o gênero não existe, para a tela mostrar o 404.
  Future<GenreCatalog?> call(String genreSlug) async {
    final genre = _genreRepository.findGenre(genreSlug);
    if (genre == null) {
      return null;
    }
    final games = await _gameRepository.getShowcasesByGenre(genre.id);
    return GenreCatalog(
      genre: genre,
      allGenres: _genreRepository.getGenres(),
      games: games,
      popularTitles: getPopularTitles(games),
    );
  }
}

class GetGenres {
  const GetGenres(this._genreRepository);

  final GenreRepository _genreRepository;

  List<Genre> call() => _genreRepository.getGenres();
}

const int _searchResultLimit = 60;
const int _suggestionCount = 5;

/// A busca inclui jogos sem promoção, porque quem procura um nome quer achá-lo pelo preço que for.
class SearchStoreCatalog {
  const SearchStoreCatalog(this._gameRepository);

  final GameRepository _gameRepository;

  Future<List<GameShowcase>> call(String searchTerm) {
    final trimmedSearchTerm = searchTerm.trim();
    if (trimmedSearchTerm.isEmpty) {
      return _gameRepository.getStoreCatalog();
    }
    return _gameRepository.searchCatalog(trimmedSearchTerm, limit: _searchResultLimit);
  }
}

/// Sugestões da barra de busca, enquanto a pessoa digita.
class SuggestStoreGames {
  const SuggestStoreGames(this._gameRepository);

  final GameRepository _gameRepository;

  Future<List<GameShowcase>> call(String searchTerm) {
    return _gameRepository.searchCatalog(searchTerm.trim(), limit: _suggestionCount);
  }
}

class GamePageData {
  const GamePageData({required this.game, required this.similarGames, required this.purchaseOption});

  final GameDetails game;
  final List<GameShowcase> similarGames;
  final PurchaseOption purchaseOption;
}

class GetGamePage {
  const GetGamePage(this._gameRepository);

  final GameRepository _gameRepository;

  /// Nulo quando o jogo não existe, para a tela mostrar o 404.
  Future<GamePageData?> call(String gameId) async {
    // As ofertas da loja servem para sugerir jogos parecidos no fim da página.
    final (game, catalog) = await (_gameRepository.getGameDetails(gameId), _gameRepository.getStoreCatalog()).wait;
    if (game == null) {
      return null;
    }
    return GamePageData(
      game: game,
      similarGames: selectSimilarGames(game, catalog),
      purchaseOption: getPurchaseOption(game),
    );
  }
}

/// As coleções da API guardam só os ids; este caso de uso traz os dados de cada jogo.
class GetGamesByIds {
  const GetGamesByIds(this._gameRepository);

  final GameRepository _gameRepository;

  Future<List<GameShowcase>> call(List<String> gameIds) => _gameRepository.getGamesByIds(gameIds);
}
