import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/genre.dart';
import '../../domain/repositories/game_repository.dart';
import '../datasources/can_api_client.dart';
import '../datasources/genre_local_data_source.dart';
import '../mappers/api_mappers.dart';
import '../models/api_models.dart';

/// Guarda o resultado de uma requisição por um tempo. Uma falha não fica
/// guardada: a próxima tentativa pede de novo.
class _TimedCache<T> {
  _TimedCache(this._duration);

  final Duration _duration;
  final Map<String, ({DateTime storedAt, Future<T> value})> _entries = {};

  Future<T> getOrLoad(String key, Future<T> Function() load) {
    final entry = _entries[key];
    if (entry != null && DateTime.now().difference(entry.storedAt) < _duration) {
      return entry.value;
    }
    final value = load();
    _entries[key] = (storedAt: DateTime.now(), value: value);
    value.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_entries[key]?.value, value)) {
          _entries.remove(key);
        }
      },
    );
    return value;
  }
}

// Catálogo da loja: cada método corresponde a uma rota de jogos da Can Games
// API, que reúne as ofertas da CheapShark e os dados da Steam.
//   getStoreCatalog      → GET /games?limit=60 (jogos em promoção)
//   getShowcasesByGenre  → GET /games?genre=:id (id do gênero na Steam)
//   searchCatalog        → GET /games?search=:termo&onSale=false
//   getGameDetails       → GET /games/:id
//
// As listas ficam em cache por 10 minutos, como no servidor do Next: abrir a
// loja de novo não espera a CheapShark e a Steam outra vez. Os detalhes de
// cada jogo também, porque o carrinho, a lista de desejos e a biblioteca
// costumam repetir os mesmos jogos.
class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl(this._apiClient);

  /// O máximo que a API devolve por página.
  static const int _catalogPageSize = 60;

  final CanApiClient _apiClient;
  final _TimedCache<List<GameShowcase>> _listCache = _TimedCache(AppConfig.catalogCacheDuration);
  final _TimedCache<GameDetails?> _detailsCache = _TimedCache(AppConfig.catalogCacheDuration);

  Future<List<GameShowcase>> _fetchGameList(Map<String, String> query) {
    final cacheKey = Uri(queryParameters: query).query;
    return _listCache.getOrLoad(cacheKey, () async {
      final data = await _apiClient.request('/games', query: query);
      final apiGames = data is List ? data.whereType<JsonMap>().map(ApiGameModel.fromJson) : <ApiGameModel>[];
      // Sem o id da Steam, a página do jogo não teria como buscá-lo depois.
      // A mesma oferta pode vir duas vezes; fica a primeira.
      final seenGameIds = <String>{};
      return [
        for (final apiGame in apiGames)
          if (apiGame.steamAppId != null && apiGame.steamAppId!.isNotEmpty && seenGameIds.add(apiGame.id))
            toGameShowcase(apiGame),
      ];
    });
  }

  @override
  Future<List<GameShowcase>> getStoreCatalog() => _fetchGameList({'limit': '$_catalogPageSize'});

  @override
  Future<List<GameShowcase>> getShowcasesByGenre(GenreId genreId) {
    return _fetchGameList({'genre': genreId.steamGenreId, 'limit': '$_catalogPageSize'});
  }

  @override
  Future<List<GameShowcase>> searchCatalog(String searchTerm, {required int limit}) {
    return _fetchGameList({'search': searchTerm, 'onSale': 'false', 'limit': '$limit'});
  }

  @override
  Future<GameDetails?> getGameDetails(String gameId) {
    // Ids da Steam são só números; qualquer outra coisa nem chega à API.
    if (!RegExp(r'^\d+$').hasMatch(gameId)) {
      return Future.value(null);
    }
    return _detailsCache.getOrLoad(gameId, () async {
      try {
        final data = await _apiClient.request('/games/$gameId');
        return data is JsonMap ? toGameDetails(ApiGameDetailsModel.fromJson(data)) : null;
      } on AppException catch (error) {
        if (error.isNotFound) {
          return null;
        }
        rethrow;
      }
    });
  }

  @override
  Future<List<GameShowcase>> getGamesByIds(List<String> gameIds) async {
    final games = await Future.wait(gameIds.map(getGameDetails));
    return games.nonNulls.toList();
  }
}

class GenreRepositoryImpl implements GenreRepository {
  const GenreRepositoryImpl();

  @override
  List<Genre> getGenres() => canGenres.values.toList();

  @override
  Genre? findGenre(String genreSlug) {
    final id = GenreId.fromSlug(genreSlug);
    return id == null ? null : canGenres[id];
  }
}
