import 'package:can_desktop/domain/entities/collection_entry.dart';
import 'package:can_desktop/domain/entities/genre.dart';
import 'package:can_desktop/domain/rules/library_rules.dart';
import 'package:can_desktop/domain/rules/wishlist_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

void main() {
  group('biblioteca', () {
    final alpha = buildGame(id: 'a', title: 'Alpha', genreIds: [GenreId.rpg]);
    final beta = buildGame(id: 'b', title: 'Beta', genreIds: [GenreId.racing]);
    final entries = [
      const CollectionEntry(gameId: 'a', addedAt: '2026-12-01T10:00:00.000Z', lastPlayedAt: '2026-12-07T10:00:00.000Z'),
      const CollectionEntry(gameId: 'b', addedAt: '2026-12-05T10:00:00.000Z'),
      // Jogo que saiu do catálogo: fica de fora.
      const CollectionEntry(gameId: 'removido', addedAt: '2026-12-06T10:00:00.000Z'),
    ];
    final items = buildLibraryItems(entries, [alpha, beta]);

    test('descarta jogos que a loja não acha mais', () {
      expect(items.map((item) => item.game.id), ['a', 'b']);
    });

    test('atividade recente usa a última partida ou, sem ela, a data da compra', () {
      final sorted = sortLibraryItems(items, LibrarySortOrder.recentActivity);
      expect(sorted.map((item) => item.game.id), ['a', 'b']);
    });

    test('filtra por gênero', () {
      final filtered = filterLibraryItems(items, const LibraryFilters(genreId: GenreId.racing));
      expect(filtered.single.game.id, 'b');
    });

    test('"Novo" vale na primeira semana e só enquanto o jogo nunca foi aberto', () {
      final now = DateTime.utc(2026, 12, 8, 12);
      expect(isNewInLibrary(items[1], now: now), isTrue);
      expect(isNewInLibrary(items[0], now: now), isFalse);
      expect(isNewInLibrary(items[1], now: DateTime.utc(2026, 12, 20)), isFalse);
    });
  });

  group('lista de desejos', () {
    final cheap = buildGame(id: 'cheap', title: 'Zeta', currentPriceInCents: 100, discountPercent: 50);
    final pricey = buildGame(id: 'pricey', title: 'Alpha', currentPriceInCents: 9000);
    final entries = [
      const CollectionEntry(gameId: 'pricey', addedAt: '2026-12-01T10:00:00.000Z'),
      const CollectionEntry(gameId: 'cheap', addedAt: '2026-12-02T10:00:00.000Z'),
    ];
    final items = buildWishlistItems(entries, [cheap, pricey]);

    test('as posições seguem a ordem da coleção, começando em 1', () {
      expect(items.map((item) => (item.game.id, item.position)), [('pricey', 1), ('cheap', 2)]);
    });

    test('ordena por menor preço e por adicionados recentemente', () {
      expect(sortWishlistItems(items, WishlistSortOrder.lowestPrice).first.game.id, 'cheap');
      expect(sortWishlistItems(items, WishlistSortOrder.recentlyAdded).first.game.id, 'cheap');
      expect(sortWishlistItems(items, WishlistSortOrder.name).first.game.id, 'pricey');
    });

    test('"só promoções" conta como filtro, a busca não', () {
      const filters = WishlistFilters(searchTerm: 'zeta', onlyDiscounted: true);
      expect(countActiveWishlistFilters(filters), 1);
      expect(filterWishlistItems(items, filters).single.game.id, 'cheap');
    });
  });
}
