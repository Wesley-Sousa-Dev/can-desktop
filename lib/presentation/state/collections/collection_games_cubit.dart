import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/collection_entry.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/usecases/catalog_usecases.dart';
import '../session/session_cubit.dart';
import 'collection_cubits.dart';

/// Cria o estado de uma tela de coleção (carrinho, desejos, biblioteca). A
/// raiz do app fornece a fábrica, então as telas não conhecem o GetIt.
typedef CreateCollectionGamesCubit = CollectionGamesCubit Function(CollectionCubit collection);

/// O que a tela de uma coleção deve mostrar agora.
enum CollectionViewState { loading, signedOut, error, ready }

class CollectionGamesState extends Equatable {
  const CollectionGamesState({required this.viewState, required this.entries, required this.games});

  final CollectionViewState viewState;
  final List<CollectionEntry> entries;

  /// Dados de cada jogo, na ordem da coleção.
  final List<GameShowcase> games;

  int get gameCount => entries.length;

  @override
  List<Object?> get props => [viewState, entries, games];
}

enum _GamesRequestStatus { loading, ready, error }

// Junta a sessão, a coleção da API e os dados de cada jogo, que chegam em
// pedidos separados, e diz à tela em que pé está o carregamento. Enquanto
// busca jogos novos, os já carregados continuam na tela, para a lista não
// piscar a cada mudança.
class CollectionGamesCubit extends Cubit<CollectionGamesState> {
  CollectionGamesCubit({
    required SessionCubit sessionCubit,
    required CollectionCubit collectionCubit,
    required this._getGamesByIds,
  }) : _sessionCubit = sessionCubit,
       _collectionCubit = collectionCubit,
       super(const CollectionGamesState(viewState: CollectionViewState.loading, entries: [], games: [])) {
    _subscriptions = [sessionCubit.stream.listen((_) => _refresh()), collectionCubit.stream.listen((_) => _refresh())];
    _refresh();
  }

  final SessionCubit _sessionCubit;
  final CollectionCubit _collectionCubit;
  final GetGamesByIds _getGamesByIds;
  late final List<StreamSubscription<Object?>> _subscriptions;

  final Map<String, GameShowcase> _gamesById = {};
  String? _requestedKey;
  _GamesRequestStatus _gamesStatus = _GamesRequestStatus.ready;

  void _refresh() {
    final gameIds = _collectionCubit.state.gameIds;
    final requestKey = gameIds.join(',');
    if (requestKey != _requestedKey) {
      _requestedKey = requestKey;
      _fetchGames(gameIds, requestKey);
    }
    _emitViewState();
  }

  Future<void> _fetchGames(List<String> gameIds, String requestKey) async {
    final missingIds = gameIds.where((gameId) => !_gamesById.containsKey(gameId)).toList();
    if (missingIds.isEmpty) {
      _gamesStatus = _GamesRequestStatus.ready;
      return;
    }
    _gamesStatus = _GamesRequestStatus.loading;
    try {
      final games = await _getGamesByIds(missingIds);
      for (final game in games) {
        _gamesById[game.id] = game;
      }
      if (requestKey == _requestedKey) {
        _gamesStatus = _GamesRequestStatus.ready;
      }
    } catch (_) {
      if (requestKey == _requestedKey) {
        _gamesStatus = _GamesRequestStatus.error;
      }
    }
    if (!isClosed) {
      _emitViewState();
    }
  }

  void _emitViewState() {
    final collection = _collectionCubit.state;
    final games = [for (final gameId in collection.gameIds) ?_gamesById[gameId]];
    // Um jogo que a loja não acha mais é descartado, então "faltar jogo" só
    // significa algo enquanto a busca ainda está em andamento ou falhou.
    final isMissingGames = games.length < collection.entries.length;

    final viewState = switch (_sessionCubit.state) {
      SessionLoading() => CollectionViewState.loading,
      SessionSignedOut() => CollectionViewState.signedOut,
      SessionSignedIn() when collection.status == CollectionStatus.error => CollectionViewState.error,
      SessionSignedIn() when _gamesStatus == _GamesRequestStatus.error && isMissingGames => CollectionViewState.error,
      SessionSignedIn() when collection.status != CollectionStatus.ready => CollectionViewState.loading,
      SessionSignedIn() when _gamesStatus == _GamesRequestStatus.loading && isMissingGames =>
        CollectionViewState.loading,
      SessionSignedIn() => CollectionViewState.ready,
    };
    emit(CollectionGamesState(viewState: viewState, entries: collection.entries, games: games));
  }

  /// Tenta de novo depois de uma falha.
  void retry() {
    if (_collectionCubit.state.status == CollectionStatus.error) {
      unawaited(_collectionCubit.reload());
    }
    _requestedKey = null;
    _refresh();
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
