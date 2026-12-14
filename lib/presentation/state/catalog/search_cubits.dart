import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/game.dart';
import '../../../domain/entities/genre.dart';
import '../../../domain/rules/catalog_rules.dart';
import '../../../domain/usecases/catalog_usecases.dart';

class SearchState extends Equatable {
  const SearchState({
    required this.filters,
    required this.sortOrder,
    required this.resultsSearchTerm,
    required this.games,
    required this.hasFailed,
    required this.hasLoadedOnce,
  });

  final CatalogFilters filters;
  final CatalogSortOrder sortOrder;

  /// Termo que a API respondeu. Enquanto ele difere do digitado, uma busca está a caminho.
  final String resultsSearchTerm;
  final List<GameShowcase> games;
  final bool hasFailed;
  final bool hasLoadedOnce;

  bool get isSearching => !hasLoadedOnce || filters.searchTerm.trim() != resultsSearchTerm;

  /// A API já buscou pelo nome; aqui entram só os filtros do painel e a ordem.
  List<GameShowcase> get visibleGames =>
      sortCatalog(filterCatalog(games, filters.copyWith(searchTerm: '')), sortOrder, searchTerm: resultsSearchTerm);

  SearchState copyWith({
    CatalogFilters? filters,
    CatalogSortOrder? sortOrder,
    String? resultsSearchTerm,
    List<GameShowcase>? games,
    bool? hasFailed,
    bool? hasLoadedOnce,
  }) {
    return SearchState(
      filters: filters ?? this.filters,
      sortOrder: sortOrder ?? this.sortOrder,
      resultsSearchTerm: resultsSearchTerm ?? this.resultsSearchTerm,
      games: games ?? this.games,
      hasFailed: hasFailed ?? this.hasFailed,
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
    );
  }

  @override
  List<Object?> get props => [filters, sortOrder, resultsSearchTerm, games, hasFailed, hasLoadedOnce];
}

// Pesquisa completa da loja: os resultados mudam enquanto a pessoa digita ou
// marca um filtro. A API é chamada a cada termo novo, depois de uma pausa na
// digitação (GET /games?search=).
class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._searchStoreCatalog, {String initialSearchTerm = '', List<GenreId> initialGenreIds = const []})
    : super(
        SearchState(
          filters: CatalogFilters(searchTerm: initialSearchTerm, genreIds: initialGenreIds),
          sortOrder: CatalogSortOrder.relevance,
          resultsSearchTerm: '',
          games: const [],
          hasFailed: false,
          hasLoadedOnce: false,
        ),
      ) {
    _search(initialSearchTerm.trim());
  }

  /// Espera a pessoa parar de digitar antes de chamar a API.
  static const Duration _searchDelay = Duration(milliseconds: 400);

  final SearchStoreCatalog _searchStoreCatalog;
  Timer? _debounceTimer;
  int _searchVersion = 0;

  Future<void> _search(String searchTerm) async {
    final currentVersion = ++_searchVersion;
    try {
      final games = await _searchStoreCatalog(searchTerm);
      if (currentVersion == _searchVersion && !isClosed) {
        emit(state.copyWith(resultsSearchTerm: searchTerm, games: games, hasFailed: false, hasLoadedOnce: true));
      }
    } catch (_) {
      if (currentVersion == _searchVersion && !isClosed) {
        emit(state.copyWith(resultsSearchTerm: searchTerm, games: const [], hasFailed: true, hasLoadedOnce: true));
      }
    }
  }

  void changeFilters(CatalogFilters filters) {
    final previousSearchTerm = state.filters.searchTerm.trim();
    emit(state.copyWith(filters: filters));
    final nextSearchTerm = filters.searchTerm.trim();
    if (nextSearchTerm != previousSearchTerm) {
      _debounceTimer?.cancel();
      if (nextSearchTerm == state.resultsSearchTerm) {
        _searchVersion++;
        return;
      }
      _debounceTimer = Timer(_searchDelay, () => _search(nextSearchTerm));
    }
  }

  void changeSortOrder(CatalogSortOrder sortOrder) => emit(state.copyWith(sortOrder: sortOrder));

  /// Limpa a busca e os filtros de uma vez.
  void clearSearchAndFilters() => changeFilters(const CatalogFilters());

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}

class SuggestionsState extends Equatable {
  const SuggestionsState({required this.searchTerm, required this.games});

  /// Termo que a API respondeu.
  final String searchTerm;
  final List<GameShowcase> games;

  @override
  List<Object?> get props => [searchTerm, games];
}

/// Sugestões da barra de busca da loja: uma busca por pausa na digitação.
class SuggestionsCubit extends Cubit<SuggestionsState> {
  SuggestionsCubit(this._suggestStoreGames) : super(const SuggestionsState(searchTerm: '', games: []));

  static const Duration _suggestionDelay = Duration(milliseconds: 300);

  final SuggestStoreGames _suggestStoreGames;
  Timer? _debounceTimer;
  String _pendingSearchTerm = '';

  void requestSuggestions(String searchTerm) {
    final trimmedSearchTerm = searchTerm.trim();
    if (trimmedSearchTerm == _pendingSearchTerm) {
      return;
    }
    _pendingSearchTerm = trimmedSearchTerm;
    _debounceTimer?.cancel();
    if (trimmedSearchTerm == state.searchTerm) {
      return;
    }
    _debounceTimer = Timer(_suggestionDelay, () async {
      List<GameShowcase> games;
      try {
        games = await _suggestStoreGames(trimmedSearchTerm);
      } catch (_) {
        // Sem sugestões, o Enter continua levando à pesquisa completa.
        games = const [];
      }
      if (trimmedSearchTerm == _pendingSearchTerm && !isClosed) {
        emit(SuggestionsState(searchTerm: trimmedSearchTerm, games: games));
      }
    });
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}
