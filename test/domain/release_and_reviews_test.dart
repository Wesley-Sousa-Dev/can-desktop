import 'package:can_desktop/domain/entities/collection_entry.dart';
import 'package:can_desktop/domain/entities/game.dart';
import 'package:can_desktop/domain/rules/catalog_rules.dart';
import 'package:can_desktop/domain/rules/library_rules.dart';
import 'package:can_desktop/domain/rules/release_and_reviews.dart';
import 'package:can_desktop/domain/rules/wishlist_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 15);
  final oldGame = buildGame(
    id: 'old',
    title: 'Antigo',
    releaseDate: '2011-08-02',
    reviewSummary: const ReviewSummary(positivePercent: 91, totalReviews: 13261),
  );
  final recentGame = buildGame(
    id: 'recent',
    title: 'Recente',
    releaseDate: '2026-11-20',
    reviewSummary: const ReviewSummary(positivePercent: 74, totalReviews: 80),
  );
  final upcomingGame = buildGame(id: 'upcoming', title: 'Futuro', releaseDate: '2027-03-01');
  final undatedGame = buildGame(id: 'undated', title: 'Sem data');

  group('getReviewLabel', () {
    test('segue as faixas da Steam', () {
      String labelOf(int positivePercent, {int totalReviews = 1000}) =>
          getReviewLabel(ReviewSummary(positivePercent: positivePercent, totalReviews: totalReviews));
      expect(labelOf(97), 'Extremamente positivas');
      expect(labelOf(85), 'Muito positivas');
      expect(labelOf(72), 'Ligeiramente positivas');
      expect(labelOf(55), 'Mistas');
      expect(labelOf(30), 'Ligeiramente negativas');
      expect(labelOf(10), 'Negativas');
    });

    test('"Extremamente positivas" só com pelo menos 500 análises', () {
      expect(getReviewLabel(const ReviewSummary(positivePercent: 98, totalReviews: 120)), 'Muito positivas');
    });
  });

  group('isGameReleased', () {
    test('compara a data de lançamento com hoje', () {
      expect(isGameReleased(oldGame, now: now), isTrue);
      expect(isGameReleased(upcomingGame, now: now), isFalse);
      expect(isGameReleased(buildGame(releaseDate: '2026-12-13'), now: now), isTrue);
    });

    test('sem data, o jogo conta como lançado', () {
      expect(isGameReleased(undatedGame, now: now), isTrue);
    });
  });

  group('ordens do catálogo', () {
    test('"Lançamento mais recente" põe os jogos sem data no fim', () {
      final sorted = sortCatalog([undatedGame, oldGame, recentGame], CatalogSortOrder.newest);
      expect(sorted.map((game) => game.id), ['recent', 'old', 'undated']);
    });

    test('"Mais bem avaliados" põe os jogos sem análises no fim', () {
      final sorted = sortCatalog([undatedGame, recentGame, oldGame], CatalogSortOrder.topRated);
      expect(sorted.map((game) => game.id), ['old', 'recent', 'undated']);
    });
  });

  group('abas da página de gênero', () {
    final games = [upcomingGame, oldGame, undatedGame, recentGame];

    test('"Mais recentes" deixa de fora os jogos ainda não lançados', () {
      final view = applyGenreView(games, GenreView.newest, now: now);
      expect(view.map((game) => game.id), ['recent', 'old', 'undated']);
    });

    test('"Mais bem avaliados" só tem os jogos com análises', () {
      final view = applyGenreView(games, GenreView.topRated, now: now);
      expect(view.map((game) => game.id), ['old', 'recent']);
    });
  });

  test('a lista de desejos e a biblioteca ordenam por lançamento e por análises', () {
    final entries = [
      const CollectionEntry(gameId: 'old', addedAt: '2026-12-01T10:00:00.000Z'),
      const CollectionEntry(gameId: 'undated', addedAt: '2026-12-02T10:00:00.000Z'),
      const CollectionEntry(gameId: 'recent', addedAt: '2026-12-03T10:00:00.000Z'),
    ];
    final games = [oldGame, recentGame, undatedGame];

    final wishlistItems = buildWishlistItems(entries, games);
    expect(sortWishlistItems(wishlistItems, WishlistSortOrder.newestRelease).map((item) => item.game.id), [
      'recent',
      'old',
      'undated',
    ]);
    expect(sortWishlistItems(wishlistItems, WishlistSortOrder.bestReviews).map((item) => item.game.id), [
      'old',
      'recent',
      'undated',
    ]);

    final libraryItems = buildLibraryItems(entries, games);
    expect(sortLibraryItems(libraryItems, LibrarySortOrder.newestRelease).map((item) => item.game.id), [
      'recent',
      'old',
      'undated',
    ]);
  });
}
