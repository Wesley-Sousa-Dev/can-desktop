import 'package:can_desktop/data/mappers/api_mappers.dart';
import 'package:can_desktop/data/models/api_models.dart';
import 'package:can_desktop/domain/entities/genre.dart';
import 'package:flutter_test/flutter_test.dart';

JsonMap _apiGame({
  int? priceInCents = 364,
  int discountPercent = 90,
  double? originalPrice = 36.49,
  String currency = 'BRL',
}) {
  return {
    'id': '48000',
    'steamAppId': '48000',
    'title': 'LIMBO',
    'shortDescription': 'Uncertain of his sister\'s fate, a boy enters LIMBO',
    'developer': 'Playdead',
    'genres': [
      {'id': 'action', 'name': 'Action'},
      {'id': 'action', 'name': 'Ação'},
      {'id': 'puzzle', 'name': 'Quebra-cabeça'},
    ],
    'priceInCents': priceInCents,
    'discountPercent': discountPercent,
    'coverImageUrl': 'https://exemplo/header.jpg',
    'tags': ['Indie'],
    'publisher': 'Playdead',
    'screenshotUrls': ['https://exemplo/1.jpg'],
    'price': {'current': 3.64, 'original': originalPrice, 'currency': currency, 'discountPercent': discountPercent},
  };
}

void main() {
  test('o preço cheio sai de price.original; o que se paga, de priceInCents', () {
    final game = toGameShowcase(ApiGameModel.fromJson(_apiGame()));
    expect(game.priceInCents, 3649);
    expect(game.currentPriceInCents, 364);
    expect(game.discountPercent, 90);
  });

  test('sem preço em reais, o desconto não vale nada', () {
    final game = toGameShowcase(ApiGameModel.fromJson(_apiGame(priceInCents: null)));
    expect(game.priceInCents, isNull);
    expect(game.discountPercent, 0);
  });

  test('preço original em outra moeda não vira preço cheio', () {
    final game = toGameShowcase(ApiGameModel.fromJson(_apiGame(currency: 'USD')));
    expect(game.priceInCents, 364);
  });

  test('gêneros repetidos ou desconhecidos ficam de fora, com os nomes da Can', () {
    final game = toGameShowcase(ApiGameModel.fromJson(_apiGame()));
    expect(game.genres.map((genre) => genre.id), [GenreId.action]);
    expect(game.genres.single.name, 'Ação');
  });

  test('campos que faltam viram vazios, e não erros', () {
    final game = toGameShowcase(ApiGameModel.fromJson(const {'id': '1', 'title': 'Sem dados'}));
    expect(game.tags, isEmpty);
    expect(game.currentPriceInCents, isNull);
  });

  test('o total do pedido chega em reais e vira centavos', () {
    final order = ApiOrderModel.fromJson(const {
      'id': 'CAN-1',
      'gameIds': ['1'],
      'paymentMethod': 'pix',
      'createdAt': '',
      'total': 3.99,
    });
    expect(order.total, 3.99);
  });
}
