import 'package:equatable/equatable.dart';

import '../../core/formatting/text_format.dart';
import '../entities/collection_entry.dart';
import '../entities/game.dart';
import '../entities/genre.dart';
import 'release_and_reviews.dart';
import 'stable_sort.dart';

// Regras da biblioteca: montar os itens, buscar, filtrar por gênero e ordenar.

class LibraryItem extends Equatable {
  const LibraryItem({required this.game, required this.addedAt, required this.lastPlayedAt});

  final GameShowcase game;
  final String addedAt;

  /// Nulo enquanto o jogo nunca foi aberto.
  final String? lastPlayedAt;

  @override
  List<Object?> get props => [game, addedAt, lastPlayedAt];
}

enum LibrarySortOrder {
  recentActivity('Atividade recente'),
  name('Nome (A a Z)'),
  recentlyAdded('Adicionados recentemente'),
  newestRelease('Lançamento mais recente');

  const LibrarySortOrder(this.label);

  final String label;
}

class LibraryFilters extends Equatable {
  const LibraryFilters({this.searchTerm = '', this.genreId});

  final String searchTerm;

  /// Nulo significa "Todos os gêneros".
  final GenreId? genreId;

  LibraryFilters copyWith({String? searchTerm, GenreId? Function()? genreId}) {
    return LibraryFilters(
      searchTerm: searchTerm ?? this.searchTerm,
      genreId: genreId != null ? genreId() : this.genreId,
    );
  }

  @override
  List<Object?> get props => [searchTerm, genreId];
}

// Jogos que saíram do catálogo ficam de fora.
List<LibraryItem> buildLibraryItems(List<CollectionEntry> entries, List<GameShowcase> games) {
  final gamesById = {for (final game in games) game.id: game};
  return [
    for (final entry in entries)
      if (gamesById[entry.gameId] case final game?)
        LibraryItem(game: game, addedAt: entry.addedAt, lastPlayedAt: entry.lastPlayedAt),
  ];
}

bool _matchesSearchTerm(Game game, String searchTerm) {
  final normalizedSearchTerm = normalizeForSearch(searchTerm);
  if (normalizedSearchTerm.isEmpty) {
    return true;
  }
  final searchableTexts = [game.title, ...game.genres.map((genre) => genre.name)];
  return searchableTexts.any((text) => normalizeForSearch(text).contains(normalizedSearchTerm));
}

List<LibraryItem> filterLibraryItems(List<LibraryItem> items, LibraryFilters filters) {
  return items
      .where(
        (item) =>
            _matchesSearchTerm(item.game, filters.searchTerm) &&
            (filters.genreId == null || item.game.genres.any((genre) => genre.id == filters.genreId)),
      )
      .toList();
}

bool hasActiveLibraryFilters(LibraryFilters filters) {
  return normalizeForSearch(filters.searchTerm).isNotEmpty || filters.genreId != null;
}

/// Gêneros que aparecem na biblioteca, em ordem alfabética, para o filtro.
List<Genre> listGenresInLibrary(List<LibraryItem> items) {
  final genresById = <GenreId, Genre>{};
  for (final item in items) {
    for (final genre in item.game.genres) {
      genresById[genre.id] = genre;
    }
  }
  return stableSorted(genresById.values, (first, second) => compareInPortuguese(first.name, second.name));
}

// A atividade mais recente é a última vez que o jogo foi aberto ou, se nunca
// foi, o momento em que entrou na biblioteca. Assim, o jogo recém-comprado
// aparece no topo, como na Steam.
String _getLastActivityAt(LibraryItem item) => item.lastPlayedAt ?? item.addedAt;

int _compareLibraryItems(LibraryItem first, LibraryItem second, LibrarySortOrder sortOrder) {
  return switch (sortOrder) {
    LibrarySortOrder.recentActivity => _getLastActivityAt(second).compareTo(_getLastActivityAt(first)),
    LibrarySortOrder.name => 0,
    LibrarySortOrder.recentlyAdded => second.addedAt.compareTo(first.addedAt),
    LibrarySortOrder.newestRelease => compareByNewestRelease(first.game, second.game),
  };
}

// Nos empates (e na ordem por nome) vale o título.
List<LibraryItem> sortLibraryItems(List<LibraryItem> items, LibrarySortOrder sortOrder) {
  return stableSorted(items, (first, second) {
    final comparison = _compareLibraryItems(first, second, sortOrder);
    return comparison != 0 ? comparison : compareInPortuguese(first.game.title, second.game.title);
  });
}

const int _daysAGameStaysNew = 7;

/// Entrou na biblioteca na última semana e ainda não foi aberto.
bool isNewInLibrary(LibraryItem item, {DateTime? now}) {
  final referenceTime = now ?? DateTime.now();
  final daysSinceAdded =
      referenceTime.difference(DateTime.parse(item.addedAt)).inMilliseconds / Duration.millisecondsPerDay;
  return item.lastPlayedAt == null && daysSinceAdded < _daysAGameStaysNew;
}
