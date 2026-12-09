import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/collection_entry.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/usecases/collection_usecases.dart';

/// idle: ninguém conectado · loading: buscando na API · ready: pronta · error: a API não respondeu.
enum CollectionStatus { idle, loading, ready, error }

class CollectionState extends Equatable {
  const CollectionState({required this.status, required this.entries});

  static const CollectionState signedOut = CollectionState(status: CollectionStatus.idle, entries: []);

  final CollectionStatus status;
  final List<CollectionEntry> entries;

  /// A maioria das telas só precisa dos ids, na ordem da coleção.
  List<String> get gameIds => [for (final entry in entries) entry.gameId];

  bool contains(String gameId) => entries.any((entry) => entry.gameId == gameId);

  @override
  List<Object?> get props => [status, entries];
}

// Coleções da conta: carrinho, lista de desejos e biblioteca, guardadas na API.
// As mudanças aparecem na tela na hora (atualização otimista). Se a API
// recusar, a coleção volta ao que era e o Future falha com o motivo.
abstract class CollectionCubit extends Cubit<CollectionState> {
  CollectionCubit(this.collection, this._getEntries) : super(CollectionState.signedOut);

  final CollectionName collection;
  final GetCollectionEntries _getEntries;

  // Cada carregamento ganha um número: a resposta de um pedido antigo não
  // sobrescreve a de um mais novo (ex.: sair e entrar rápido).
  int _loadVersion = 0;

  void _setEntries(List<CollectionEntry> entries) {
    if (!isClosed) {
      emit(CollectionState(status: CollectionStatus.ready, entries: List.unmodifiable(entries)));
    }
  }

  Future<void> reload() async {
    final currentLoadVersion = ++_loadVersion;
    emit(
      CollectionState(
        status: state.status == CollectionStatus.ready ? CollectionStatus.ready : CollectionStatus.loading,
        entries: state.entries,
      ),
    );
    try {
      final entries = await _getEntries(collection);
      if (currentLoadVersion == _loadVersion) {
        _setEntries(entries);
      }
    } catch (_) {
      if (currentLoadVersion == _loadVersion && !isClosed) {
        emit(CollectionState(status: CollectionStatus.error, entries: state.entries));
      }
    }
  }

  /// Volta ao estado de quem não está conectado.
  void reset() {
    _loadVersion++;
    emit(CollectionState.signedOut);
  }

  /// Aplica a mudança na hora e desfaz se a API recusar.
  Future<void> updateOptimistically(
    List<CollectionEntry> nextEntries,
    Future<List<CollectionEntry>?> Function() request,
  ) async {
    final previousEntries = state.entries;
    _setEntries(nextEntries);
    try {
      final confirmedEntries = await request();
      if (confirmedEntries != null) {
        _setEntries(confirmedEntries);
      }
    } catch (_) {
      _setEntries(previousEntries);
      rethrow;
    }
  }

  List<CollectionEntry> replaceEntry(CollectionEntry savedEntry) {
    return [for (final entry in state.entries) entry.gameId == savedEntry.gameId ? savedEntry : entry];
  }
}

/// Carrinho e lista de desejos: aceitam adicionar e remover jogos.
abstract class EditableCollectionCubit extends CollectionCubit {
  EditableCollectionCubit(
    super.collection,
    super.getEntries,
    this._addGameToCollection,
    this._removeGameFromCollection,
  );

  final AddGameToCollection _addGameToCollection;
  final RemoveGameFromCollection _removeGameFromCollection;

  Future<void> add(Game game) async {
    if (state.contains(game.id)) {
      return;
    }
    final optimisticEntry = CollectionEntry(gameId: game.id, addedAt: DateTime.now().toUtc().toIso8601String());
    await updateOptimistically([...state.entries, optimisticEntry], () async {
      final savedEntry = await _addGameToCollection(collection, game);
      return replaceEntry(savedEntry);
    });
  }

  Future<void> remove(String gameId) async {
    await updateOptimistically(
      [
        for (final entry in state.entries)
          if (entry.gameId != gameId) entry,
      ],
      () async {
        await _removeGameFromCollection(collection, gameId);
        return null;
      },
    );
  }
}

class CartCubit extends EditableCollectionCubit {
  CartCubit(GetCollectionEntries getEntries, AddGameToCollection add, RemoveGameFromCollection remove)
    : super(CollectionName.cart, getEntries, add, remove);
}

class WishlistCubit extends EditableCollectionCubit {
  WishlistCubit(
    GetCollectionEntries getEntries,
    AddGameToCollection add,
    RemoveGameFromCollection remove,
    this._moveWishlistGame,
  ) : super(CollectionName.wishlist, getEntries, add, remove);

  final MoveWishlistGame _moveWishlistGame;

  /// Leva o jogo para a posição que [targetGameId] ocupa agora.
  Future<void> move(String gameId, String targetGameId) async {
    final movedEntry = state.entries.where((entry) => entry.gameId == gameId).firstOrNull;
    final targetIndex = state.entries.indexWhere((entry) => entry.gameId == targetGameId);
    if (movedEntry == null || targetIndex == -1 || gameId == targetGameId) {
      return;
    }
    // Tirar o jogo antes de inserir faz ele ficar depois do alvo quando desce
    // e antes do alvo quando sobe. A API segue a mesma regra com "position".
    final reorderedEntries = [
      for (final entry in state.entries)
        if (entry.gameId != gameId) entry,
    ]..insert(targetIndex, movedEntry);
    await updateOptimistically(reorderedEntries, () => _moveWishlistGame(gameId, targetIndex));
  }
}

/// A biblioteca não aceita adicionar nem remover: os jogos só entram por uma compra.
class LibraryCubit extends CollectionCubit {
  LibraryCubit(GetCollectionEntries getEntries, this._launchGame) : super(CollectionName.library, getEntries);

  final LaunchGame _launchGame;

  /// Registra que o jogo foi aberto agora.
  Future<void> markPlayed(String gameId) async {
    final playedAt = DateTime.now().toUtc().toIso8601String();
    await updateOptimistically([
      for (final entry in state.entries) entry.gameId == gameId ? entry.copyWith(lastPlayedAt: playedAt) : entry,
    ], () async => replaceEntry(await _launchGame(gameId)));
  }
}
