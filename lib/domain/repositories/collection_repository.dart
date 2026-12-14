import '../entities/collection_entry.dart';
import '../entities/game.dart';
import '../entities/order.dart';

/// Coleções da conta guardadas na API. A ordem dos itens é a ordem da lista.
abstract interface class CollectionRepository {
  Future<List<CollectionEntry>> getEntries(CollectionName collection);

  /// Só carrinho e lista de desejos: a biblioteca não aceita POST.
  Future<CollectionEntry> addGame(CollectionName collection, Game game);

  /// Só carrinho e lista de desejos: a biblioteca não aceita DELETE.
  Future<void> removeGame(CollectionName collection, String gameId);

  /// Leva o jogo da lista de desejos para a posição indicada e devolve a lista nova.
  Future<List<CollectionEntry>> moveWishlistGame(String gameId, int position);

  /// Registra que o jogo da biblioteca foi aberto agora.
  Future<CollectionEntry> markLibraryGamePlayed(String gameId);
}

/// Pedidos de compra.
abstract interface class OrderRepository {
  Future<Order> placeOrder(OrderRequest orderRequest);
}
