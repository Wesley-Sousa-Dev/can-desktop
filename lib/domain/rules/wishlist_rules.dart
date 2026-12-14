import 'package:equatable/equatable.dart';

import '../../core/formatting/text_format.dart';
import '../entities/collection_entry.dart';
import '../entities/game.dart';
import 'pricing.dart';
import 'release_and_reviews.dart';
import 'stable_sort.dart';

// Regras da lista de desejos: montar os itens, buscar, filtrar e ordenar.

class WishlistItem extends Equatable {
  const WishlistItem({required this.game, required this.addedAt, required this.position});

  final GameShowcase game;
  final String addedAt;

  /// Posição escolhida pela pessoa, começando em 1.
  final int position;

  @override
  List<Object?> get props => [game, addedAt, position];
}

enum WishlistSortOrder {
  custom('Posição personalizada'),
  name('Nome (A a Z)'),
  lowestPrice('Menor preço'),
  biggestDiscount('Maior desconto'),
  recentlyAdded('Adicionados recentemente'),
  newestRelease('Lançamento mais recente'),
  bestReviews('Melhores análises');

  const WishlistSortOrder(this.label);

  final String label;
}

class WishlistFilters extends Equatable {
  const WishlistFilters({this.searchTerm = '', this.onlyDiscounted = false, this.priceLimit = PriceLimit.any});

  final String searchTerm;
  final bool onlyDiscounted;
  final PriceLimit priceLimit;

  WishlistFilters copyWith({String? searchTerm, bool? onlyDiscounted, PriceLimit? priceLimit}) {
    return WishlistFilters(
      searchTerm: searchTerm ?? this.searchTerm,
      onlyDiscounted: onlyDiscounted ?? this.onlyDiscounted,
      priceLimit: priceLimit ?? this.priceLimit,
    );
  }

  @override
  List<Object?> get props => [searchTerm, onlyDiscounted, priceLimit];
}

// Jogos que saíram do catálogo ficam de fora, e as posições continuam em sequência.
List<WishlistItem> buildWishlistItems(List<CollectionEntry> entries, List<GameShowcase> games) {
  final gamesById = {for (final game in games) game.id: game};
  final items = <WishlistItem>[];
  for (final entry in entries) {
    final game = gamesById[entry.gameId];
    if (game != null) {
      items.add(WishlistItem(game: game, addedAt: entry.addedAt, position: items.length + 1));
    }
  }
  return items;
}

// A busca olha o nome, as categorias e os gêneros, como a da Steam.
bool _matchesSearchTerm(GameShowcase game, String searchTerm) {
  final normalizedSearchTerm = normalizeForSearch(searchTerm);
  if (normalizedSearchTerm.isEmpty) {
    return true;
  }
  final searchableTexts = [game.title, ...game.tags, ...game.genres.map((genre) => genre.name)];
  return searchableTexts.any((text) => normalizeForSearch(text).contains(normalizedSearchTerm));
}

List<WishlistItem> filterWishlistItems(List<WishlistItem> items, WishlistFilters filters) {
  return items
      .where(
        (item) =>
            _matchesSearchTerm(item.game, filters.searchTerm) &&
            (!filters.onlyDiscounted || item.game.discountPercent > 0) &&
            isWithinPriceLimit(item.game, filters.priceLimit),
      )
      .toList();
}

/// Quantos filtros do painel estão ligados. A busca fica de fora, porque tem o próprio campo.
int countActiveWishlistFilters(WishlistFilters filters) {
  return [filters.onlyDiscounted, filters.priceLimit != PriceLimit.any].where((isActive) => isActive).length;
}

bool hasActiveWishlistSearchOrFilters(WishlistFilters filters) {
  return normalizeForSearch(filters.searchTerm).isNotEmpty || countActiveWishlistFilters(filters) > 0;
}

int _compareWishlistItems(WishlistItem first, WishlistItem second, WishlistSortOrder sortOrder) {
  return switch (sortOrder) {
    WishlistSortOrder.custom => first.position.compareTo(second.position),
    WishlistSortOrder.name => compareInPortuguese(first.game.title, second.game.title),
    // Jogo sem preço em reais vale "infinito" e vai para o fim; dois assim empatam.
    WishlistSortOrder.lowestPrice => getComparablePriceInCents(
      first.game,
    ).compareTo(getComparablePriceInCents(second.game)),
    WishlistSortOrder.biggestDiscount => second.game.discountPercent.compareTo(first.game.discountPercent),
    WishlistSortOrder.recentlyAdded => second.addedAt.compareTo(first.addedAt),
    WishlistSortOrder.newestRelease => compareByNewestRelease(first.game, second.game),
    WishlistSortOrder.bestReviews => compareByBestReviews(first.game, second.game),
  };
}

// Nos empates vale a posição personalizada, para a ordem nunca ficar aleatória.
List<WishlistItem> sortWishlistItems(List<WishlistItem> items, WishlistSortOrder sortOrder) {
  return stableSorted(items, (first, second) {
    final comparison = _compareWishlistItems(first, second, sortOrder);
    return comparison != 0 ? comparison : first.position.compareTo(second.position);
  });
}
