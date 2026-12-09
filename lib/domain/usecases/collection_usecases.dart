import '../entities/collection_entry.dart';
import '../entities/game.dart';
import '../entities/order.dart';
import '../repositories/collection_repository.dart';

// Casos de uso das coleções da conta e da compra.
//   GET /cart, /wishlist, /library     → GetCollectionEntries
//   POST /cart, /wishlist              → AddGameToCollection
//   DELETE /cart/:id, /wishlist/:id    → RemoveGameFromCollection
//   PATCH /wishlist/:id (posição)      → MoveWishlistGame
//   PATCH /library/:id (lastPlayedAt)  → LaunchGame
//   POST /orders                       → PlaceOrder

class GetCollectionEntries {
  const GetCollectionEntries(this._collectionRepository);

  final CollectionRepository _collectionRepository;

  Future<List<CollectionEntry>> call(CollectionName collection) => _collectionRepository.getEntries(collection);
}

class AddGameToCollection {
  const AddGameToCollection(this._collectionRepository);

  final CollectionRepository _collectionRepository;

  Future<CollectionEntry> call(CollectionName collection, Game game) {
    assert(collection != CollectionName.library, 'A biblioteca só recebe jogos por uma compra.');
    return _collectionRepository.addGame(collection, game);
  }
}

class RemoveGameFromCollection {
  const RemoveGameFromCollection(this._collectionRepository);

  final CollectionRepository _collectionRepository;

  Future<void> call(CollectionName collection, String gameId) {
    assert(collection != CollectionName.library, 'Jogos comprados não saem da biblioteca.');
    return _collectionRepository.removeGame(collection, gameId);
  }
}

class MoveWishlistGame {
  const MoveWishlistGame(this._collectionRepository);

  final CollectionRepository _collectionRepository;

  Future<List<CollectionEntry>> call(String gameId, int position) {
    return _collectionRepository.moveWishlistGame(gameId, position);
  }
}

// "Jogar" não abre o jogo de verdade (a Can não instala nada): só registra a
// sessão, que alimenta a ordem por atividade recente.
class LaunchGame {
  const LaunchGame(this._collectionRepository);

  final CollectionRepository _collectionRepository;

  Future<CollectionEntry> call(String gameId) => _collectionRepository.markLibraryGamePlayed(gameId);
}

// O pagamento em si acontece fora da Can, no parceiro de pagamento (gateway),
// que não faz parte deste projeto. Por isso a API sempre aprova o pedido: ela
// põe os jogos na biblioteca, tira da lista de desejos e esvazia o carrinho.
class PlaceOrder {
  const PlaceOrder(this._orderRepository);

  final OrderRepository _orderRepository;

  Future<Order> call(OrderRequest orderRequest) => _orderRepository.placeOrder(orderRequest);
}
