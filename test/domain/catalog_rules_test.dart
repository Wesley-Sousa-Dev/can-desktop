import 'package:can_desktop/domain/entities/genre.dart';
import 'package:can_desktop/domain/rules/catalog_rules.dart';
import 'package:can_desktop/domain/rules/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

void main() {
  final orbit = buildGame(id: 'orbit', title: 'Órbita Zero', genreIds: [GenreId.action], discountPercent: 50);
  final racer = buildGame(id: 'racer', title: 'Turbo Racer', genreIds: [GenreId.racing], tags: ['Órbita']);
  final legend = buildGame(
    id: 'legend',
    title: 'Legend of Orbs',
    genreIds: [GenreId.rpg, GenreId.action],
    currentPriceInCents: 1500,
    discountPercent: 70,
  );
  final catalog = [orbit, racer, legend];

  group('busca', () {
    test('ignora acentos e maiúsculas, e o nome vale mais que o marcador', () {
      final results = sortCatalog(
        filterCatalog(catalog, const CatalogFilters(searchTerm: 'orbita')),
        CatalogSortOrder.relevance,
        searchTerm: 'orbita',
      );
      expect(results.map((game) => game.id), ['orbit', 'racer']);
    });
  });

  group('filtros', () {
    test('o jogo precisa ter todos os gêneros marcados', () {
      final results = filterCatalog(catalog, const CatalogFilters(genreIds: [GenreId.action, GenreId.rpg]));
      expect(results, [legend]);
    });

    test('contam o preço, a promoção e cada gênero, mas não a busca', () {
      const filters = CatalogFilters(
        searchTerm: 'x',
        priceLimit: PriceLimit.upTo20,
        onlyDiscounted: true,
        genreIds: [GenreId.rpg],
      );
      expect(countActiveCatalogFilters(filters), 3);
    });

    test('contam os jogos de cada gênero, do maior para o menor', () {
      final counts = countGamesByGenre(catalog);
      expect(counts.first.genre.id, GenreId.action);
      expect(counts.first.count, 2);
    });
  });

  group('ordenação', () {
    test('é estável: os empates mantêm a ordem recomendada da API', () {
      final sameDiscount = [
        buildGame(id: 'a', discountPercent: 10),
        buildGame(id: 'b', discountPercent: 90),
        buildGame(id: 'c', discountPercent: 10),
        buildGame(id: 'd', discountPercent: 10),
      ];
      final sorted = sortCatalog(sameDiscount, CatalogSortOrder.biggestDiscount);
      expect(sorted.map((game) => game.id), ['b', 'a', 'c', 'd']);
    });

    test('jogos sem preço vão para o fim na ordem por preço', () {
      final games = [
        buildGame(id: 'semPreco', priceInCents: null, currentPriceInCents: null),
        buildGame(id: 'barato', currentPriceInCents: 100),
      ];
      expect(sortCatalog(games, CatalogSortOrder.lowestPrice).map((game) => game.id), ['barato', 'semPreco']);
    });
  });

  group('vitrines da loja', () {
    test('jogos recomendados no carrossel precisam de capturas de tela', () {
      final withScreenshots = buildGame(id: 'shots', screenshotUrls: ['url']);
      expect(selectFeaturedGames([orbit, withScreenshots]), [withScreenshots]);
    });

    test('ofertas especiais não repetem os jogos recomendados e só trazem descontos', () {
      expect(selectSpecialOffers(catalog, [orbit]), [legend]);
    });

    test('jogos parecidos têm gêneros em comum, e não o próprio jogo', () {
      expect(selectSimilarGames(orbit, catalog), [legend]);
    });
  });
}
