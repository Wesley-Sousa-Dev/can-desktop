import 'package:equatable/equatable.dart';

import '../../core/formatting/text_format.dart';
import '../entities/game.dart';
import '../entities/genre.dart';
import 'pricing.dart';
import 'release_and_reviews.dart';
import 'stable_sort.dart';

// Regras da busca da loja, das listas da página de gênero e das vitrines da
// loja. São funções puras sobre a lista que a API já entregou (GET /games): a
// API traz os jogos, e a ordem, os filtros e as abas são decididos aqui.
//
// A ordem em que a API devolve os jogos é a "recomendada": a CheapShark já
// ordena as ofertas pela qualidade (DealRating). Por isso as ordenações abaixo
// são estáveis e mantêm essa ordem entre os empates.

// ---------- Busca ----------

/// Quanto mais alto, mais o jogo combina com a busca. Zero: não combina.
int _getSearchRelevance(GameShowcase game, String searchTerm) {
  final normalizedSearchTerm = normalizeForSearch(searchTerm);
  if (normalizedSearchTerm.isEmpty) {
    return 1;
  }
  final normalizedTitle = normalizeForSearch(game.title);
  if (normalizedTitle.startsWith(normalizedSearchTerm)) {
    return 4;
  }
  if (normalizedTitle.split(RegExp(r'\s+')).any((word) => word.startsWith(normalizedSearchTerm))) {
    return 3;
  }
  if (normalizedTitle.contains(normalizedSearchTerm)) {
    return 2;
  }
  final otherTexts = [...game.tags, ...game.genres.map((genre) => genre.name), game.developer];
  return otherTexts.any((text) => normalizeForSearch(text).contains(normalizedSearchTerm)) ? 1 : 0;
}

/// O nome vale mais que categoria, gênero ou desenvolvedora; no empate, fica a ordem recomendada.
List<T> _sortByRelevance<T extends GameShowcase>(List<T> games, String searchTerm) {
  return stableSorted(
    games,
    (first, second) => _getSearchRelevance(second, searchTerm).compareTo(_getSearchRelevance(first, searchTerm)),
  );
}

/// Sugestões da barra de busca: aparecem a partir de 2 letras.
const int minimumSuggestionLength = 2;

// ---------- Filtros ----------

class CatalogFilters extends Equatable {
  const CatalogFilters({
    this.searchTerm = '',
    this.priceLimit = PriceLimit.any,
    this.onlyDiscounted = false,
    this.genreIds = const [],
  });

  final String searchTerm;
  final PriceLimit priceLimit;
  final bool onlyDiscounted;

  /// O jogo precisa ter todos os gêneros marcados.
  final List<GenreId> genreIds;

  CatalogFilters copyWith({String? searchTerm, PriceLimit? priceLimit, bool? onlyDiscounted, List<GenreId>? genreIds}) {
    return CatalogFilters(
      searchTerm: searchTerm ?? this.searchTerm,
      priceLimit: priceLimit ?? this.priceLimit,
      onlyDiscounted: onlyDiscounted ?? this.onlyDiscounted,
      genreIds: genreIds ?? this.genreIds,
    );
  }

  @override
  List<Object?> get props => [searchTerm, priceLimit, onlyDiscounted, genreIds];
}

/// Só filtra: a ordem que chega é mantida, para não desfazer a aba ou a ordenação escolhida.
List<T> filterCatalog<T extends GameShowcase>(List<T> games, CatalogFilters filters) {
  return games
      .where(
        (game) =>
            _getSearchRelevance(game, filters.searchTerm) > 0 &&
            isWithinPriceLimit(game, filters.priceLimit) &&
            (!filters.onlyDiscounted || game.discountPercent > 0) &&
            filters.genreIds.every((genreId) => game.genres.any((genre) => genre.id == genreId)),
      )
      .toList();
}

/// Quantos filtros do painel estão ligados. A busca fica de fora, porque tem o próprio campo.
int countActiveCatalogFilters(CatalogFilters filters) {
  return (filters.priceLimit != PriceLimit.any ? 1 : 0) + (filters.onlyDiscounted ? 1 : 0) + filters.genreIds.length;
}

class GenreCount {
  GenreCount(this.genre);

  final Genre genre;
  int count = 0;
}

/// Gêneros presentes na lista, com quantos jogos cada um tem, como no painel da Steam.
List<GenreCount> countGamesByGenre(List<Game> games, {GenreId? ignoredGenreId}) {
  final countsByGenreId = <GenreId, GenreCount>{};
  for (final game in games) {
    for (final genre in game.genres) {
      if (genre.id == ignoredGenreId) {
        continue;
      }
      countsByGenreId.putIfAbsent(genre.id, () => GenreCount(genre)).count += 1;
    }
  }
  return stableSorted(countsByGenreId.values, (first, second) {
    final countComparison = second.count.compareTo(first.count);
    return countComparison != 0 ? countComparison : compareInPortuguese(first.genre.name, second.genre.name);
  });
}

// ---------- Ordenação ----------

enum CatalogSortOrder {
  relevance('Relevância'),
  biggestDiscount('Maior desconto'),
  newest('Lançamento mais recente'),
  topRated('Mais bem avaliados'),
  lowestPrice('Menor preço'),
  name('Nome (A a Z)');

  const CatalogSortOrder(this.label);

  final String label;
}

int _compareByDiscount(Game first, Game second) => second.discountPercent.compareTo(first.discountPercent);

// Jogo sem preço em reais vale "infinito" e vai para o fim; dois assim empatam.
int _compareByPrice(Game first, Game second) =>
    getComparablePriceInCents(first).compareTo(getComparablePriceInCents(second));

int _compareByName(Game first, Game second) => compareInPortuguese(first.title, second.title);

/// A relevância depende do que foi buscado; as outras ordens, só dos jogos.
List<T> sortCatalog<T extends GameShowcase>(List<T> games, CatalogSortOrder sortOrder, {String searchTerm = ''}) {
  return switch (sortOrder) {
    CatalogSortOrder.relevance => _sortByRelevance(games, searchTerm),
    CatalogSortOrder.biggestDiscount => stableSorted(games, _compareByDiscount),
    CatalogSortOrder.newest => stableSorted(games, compareByNewestRelease),
    CatalogSortOrder.topRated => stableSorted(games, compareByBestReviews),
    CatalogSortOrder.lowestPrice => stableSorted(games, _compareByPrice),
    CatalogSortOrder.name => stableSorted(games, _compareByName),
  };
}

// ---------- Abas da página de gênero ----------

enum GenreView {
  all('Tudo'),
  newest('Mais recentes'),
  topRated('Mais bem avaliados'),
  biggestDiscount('Maiores descontos'),
  lowestPrice('Menor preço');

  const GenreView(this.label);

  final String label;
}

/// Cada aba é a lista do gênero em uma ordem, como as da Steam. "Tudo" é a
/// ordem recomendada. "Mais recentes" só tem os jogos já lançados, e "Mais bem
/// avaliados", só os que têm análises.
List<T> applyGenreView<T extends GameShowcase>(List<T> games, GenreView view, {DateTime? now}) {
  return switch (view) {
    GenreView.all => games,
    GenreView.newest => sortCatalog(
      games.where((game) => isGameReleased(game, now: now)).toList(),
      CatalogSortOrder.newest,
    ),
    GenreView.topRated => sortCatalog(
      games.where((game) => game.reviewSummary != null).toList(),
      CatalogSortOrder.topRated,
    ),
    GenreView.biggestDiscount => sortCatalog(games, CatalogSortOrder.biggestDiscount),
    GenreView.lowestPrice => sortCatalog(games, CatalogSortOrder.lowestPrice),
  };
}

const int _popularTitleCount = 5;

/// Títulos populares: as 5 primeiras ofertas recomendadas do gênero (2 grandes e 3 menores).
List<T> getPopularTitles<T extends GameShowcase>(List<T> games) => games.take(_popularTitleCount).toList();

// ---------- Vitrines da loja ----------

const int _featuredGameCount = 5;
const int _specialOfferCount = 8;
const int _catalogTabGameCount = 6;
const int _budgetPriceInCents = 2000;
const int _midRangePriceInCents = 5000;

/// Recomendados: as primeiras ofertas recomendadas que têm capturas de tela para o carrossel.
List<T> selectFeaturedGames<T extends GameShowcase>(List<T> games) {
  return games.where((game) => game.screenshotUrls.isNotEmpty).take(_featuredGameCount).toList();
}

List<T> _excludeGames<T extends GameShowcase>(List<T> games, List<T> excludedGames) {
  final excludedGameIds = excludedGames.map((game) => game.id).toSet();
  return games.where((game) => !excludedGameIds.contains(game.id)).toList();
}

/// Ofertas especiais: os maiores descontos, sem repetir as recomendações de cima.
List<T> selectSpecialOffers<T extends GameShowcase>(List<T> games, List<T> featuredGames) {
  final discountedGames = _excludeGames(games, featuredGames).where((game) => game.discountPercent > 0).toList();
  return sortCatalog(discountedGames, CatalogSortOrder.biggestDiscount).take(_specialOfferCount).toList();
}

/// Recomendados: as ofertas seguintes da lista da API, depois das recomendações.
List<T> selectRecommendedGames<T extends GameShowcase>(List<T> games, List<T> featuredGames) {
  return _excludeGames(games, featuredGames).take(_catalogTabGameCount).toList();
}

/// Jogos até R$ 20, dos mais baratos para os mais caros. Jogos em outra moeda ficam de fora.
List<T> selectBudgetGames<T extends GameShowcase>(List<T> games) {
  final budgetGames = games.where((game) => getComparablePriceInCents(game) <= _budgetPriceInCents).toList();
  return sortCatalog(budgetGames, CatalogSortOrder.lowestPrice).take(_catalogTabGameCount).toList();
}

/// Jogos acima de R$ 20 e até R$ 50, na ordem recomendada. Jogos em outra moeda ficam de fora.
List<T> selectMidRangeGames<T extends GameShowcase>(List<T> games) {
  return games
      .where((game) {
        final priceInCents = getComparablePriceInCents(game);
        return priceInCents > _budgetPriceInCents && priceInCents <= _midRangePriceInCents;
      })
      .take(_catalogTabGameCount)
      .toList();
}

// ---------- Jogos parecidos ----------

const int _similarGameCount = 4;

int _countSharedGenres(Game first, Game second) {
  final secondGameGenreIds = second.genres.map((genre) => genre.id).toSet();
  return first.genres.where((genre) => secondGameGenreIds.contains(genre.id)).length;
}

/// Jogos com mais gêneros em comum aparecem primeiro; no empate, fica a ordem recomendada.
List<T> selectSimilarGames<T extends GameShowcase>(Game game, List<T> games) {
  final candidates = games.where((candidate) => candidate.id != game.id && _countSharedGenres(game, candidate) > 0);
  return stableSorted(
    candidates,
    (first, second) => _countSharedGenres(game, second).compareTo(_countSharedGenres(game, first)),
  ).take(_similarGameCount).toList();
}
