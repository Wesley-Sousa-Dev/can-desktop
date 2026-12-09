import '../../core/errors/app_exception.dart';
import '../../domain/entities/collection_entry.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/collection_repository.dart';
import '../datasources/can_api_client.dart';
import '../mappers/api_mappers.dart';
import '../models/api_models.dart';

// Coleções da conta: carrinho, lista de desejos e biblioteca, guardadas na API.
// A biblioteca não aceita POST nem DELETE: os jogos só entram nela por uma
// compra (POST /orders) e não saem mais.
class CollectionRepositoryImpl implements CollectionRepository {
  CollectionRepositoryImpl(this._apiClient);

  final CanApiClient _apiClient;

  CollectionEntry _readEntry(Object? data) {
    if (data is! JsonMap) {
      throw const AppException(500, AppException.genericServerMessage);
    }
    return toCollectionEntry(ApiCollectionEntryModel.fromJson(data));
  }

  List<CollectionEntry> _readEntries(Object? data) {
    final items = data is List ? data.whereType<JsonMap>() : const <JsonMap>[];
    return [for (final item in items) toCollectionEntry(ApiCollectionEntryModel.fromJson(item))];
  }

  @override
  Future<List<CollectionEntry>> getEntries(CollectionName collection) async {
    return _readEntries(await _apiClient.request(collection.apiPath, authenticated: true));
  }

  @override
  Future<CollectionEntry> addGame(CollectionName collection, Game game) async {
    final data = await _apiClient.request(
      collection.apiPath,
      method: HttpMethod.post,
      authenticated: true,
      body: {'game': toCollectionGameSnapshot(game)},
    );
    return _readEntry(data);
  }

  @override
  Future<void> removeGame(CollectionName collection, String gameId) async {
    await _apiClient.request(
      '${collection.apiPath}/${Uri.encodeComponent(gameId)}',
      method: HttpMethod.delete,
      authenticated: true,
    );
  }

  @override
  Future<List<CollectionEntry>> moveWishlistGame(String gameId, int position) async {
    final data = await _apiClient.request(
      '${CollectionName.wishlist.apiPath}/${Uri.encodeComponent(gameId)}',
      method: HttpMethod.patch,
      authenticated: true,
      body: {'position': position},
    );
    return _readEntries(data);
  }

  @override
  Future<CollectionEntry> markLibraryGamePlayed(String gameId) async {
    final data = await _apiClient.request(
      '${CollectionName.library.apiPath}/${Uri.encodeComponent(gameId)}',
      method: HttpMethod.patch,
      authenticated: true,
    );
    return _readEntry(data);
  }
}

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._apiClient);

  final CanApiClient _apiClient;

  /// Lança AppException quando a API recusa o pedido (ex.: carrinho desatualizado).
  @override
  Future<Order> placeOrder(OrderRequest orderRequest) async {
    final data = await _apiClient.request(
      '/orders',
      method: HttpMethod.post,
      authenticated: true,
      body: {'gameIds': orderRequest.gameIds, 'paymentMethod': orderRequest.paymentMethod.apiValue},
    );
    if (data is! JsonMap) {
      throw const AppException(500, AppException.genericServerMessage);
    }
    return toOrder(ApiOrderModel.fromJson(data), orderRequest.paymentMethod);
  }
}
