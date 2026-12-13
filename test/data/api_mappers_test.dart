import 'package:can_desktop/data/mappers/api_mappers.dart';
import 'package:can_desktop/data/models/api_models.dart';
import 'package:can_desktop/domain/entities/game.dart';
import 'package:can_desktop/domain/entities/genre.dart';
import 'package:can_desktop/domain/entities/money.dart';
import 'package:can_desktop/domain/entities/order.dart';
import 'package:flutter_test/flutter_test.dart';

// Dados no formato da Can Games API, tirados de respostas reais (LIMBO).
JsonMap _apiGame({
  int? priceInCents = 364,
  int discountPercent = 90,
  double? currentPrice = 3.64,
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
      {'id': '1', 'name': 'Ação'},
      {'id': '25', 'name': 'Aventura'},
      {'id': '23', 'name': 'Indie'},
    ],
    'priceInCents': priceInCents,
    'discountPercent': discountPercent,
    'coverImageUrl': 'https://exemplo/header.jpg',
    'tags': ['Ação', 'Aventura', 'Indie'],
    'publisher': 'Playdead',
    'screenshotUrls': ['https://exemplo/1.jpg'],
    'price': {'current': currentPrice, 'original': originalPrice, 'currency': currency},
  };
}

JsonMap _apiGameDetails(Map<String, Object?> extraFields) => {..._apiGame(), ...extraFields};

void main() {
  group('preço', () {
    test('o preço cheio sai de price.original; o que se paga, de priceInCents', () {
      final game = toGameShowcase(ApiGameModel.fromJson(_apiGame()));
      expect(game.priceInCents, 3649);
      expect(game.currentPriceInCents, 364);
      expect(game.discountPercent, 90);
      expect(game.currencyCode, 'BRL');
    });

    test('sem preço, o desconto não vale nada', () {
      final game = toGameShowcase(ApiGameModel.fromJson(_apiGame(priceInCents: null)));
      expect(game.priceInCents, isNull);
      expect(game.discountPercent, 0);
    });

    test('o preço em dólar da CheapShark fica em dólar, com o preço cheio na mesma moeda', () {
      final game = toGameShowcase(
        ApiGameModel.fromJson(_apiGame(priceInCents: 149, currentPrice: 1.49, originalPrice: 14.99, currency: 'USD')),
      );
      expect(game.currencyCode, 'USD');
      expect(game.currentPriceInCents, 149);
      expect(game.priceInCents, 1499);
      expect(game.discountPercent, 90);
    });

    test('o jogo vai para o carrinho com o preço a pagar e a moeda', () {
      final game = toGameShowcase(
        ApiGameModel.fromJson(_apiGame(priceInCents: 149, currentPrice: 1.49, originalPrice: 14.99, currency: 'USD')),
      );
      expect(toCollectionGameSnapshot(game), {
        'id': '48000',
        'title': 'LIMBO',
        'priceInCents': 149,
        'price': {'currency': 'USD'},
      });
    });
  });

  test('os gêneros vêm pelo id da Steam, com os nomes da Can; os que a Can não tem ficam de fora', () {
    final game = toGameShowcase(ApiGameModel.fromJson(_apiGame()));
    expect(game.genres.map((genre) => genre.id), [GenreId.action, GenreId.adventure]);
    expect(game.genres.first.name, 'Ação');
  });

  test('lê a data de lançamento e o resumo das análises', () {
    final game = toGameShowcase(
      ApiGameModel.fromJson({
        ..._apiGame(),
        'releaseDate': '2011-08-02',
        'reviewSummary': {'positivePercent': 91, 'totalReviews': 13261},
      }),
    );
    expect(game.releaseDate, '2011-08-02');
    expect(game.reviewSummary, const ReviewSummary(positivePercent: 91, totalReviews: 13261));
  });

  test('data que a API não leu e análises sem nenhuma avaliação ficam nulas', () {
    final game = toGameShowcase(
      ApiGameModel.fromJson({
        ..._apiGame(),
        'releaseDate': '',
        'reviewSummary': {'positivePercent': 0, 'totalReviews': 0},
      }),
    );
    expect(game.releaseDate, isNull);
    expect(game.reviewSummary, isNull);
  });

  test('campos que faltam viram vazios, e não erros', () {
    final game = toGameShowcase(ApiGameModel.fromJson(const {'id': '1', 'title': 'Sem dados'}));
    expect(game.tags, isEmpty);
    expect(game.currentPriceInCents, isNull);
    expect(game.currencyCode, 'BRL');
  });

  group('parseRequirementItems', () {
    test('lê "Rótulo: valor" e troca os rótulos da Steam pelos da Can', () {
      final items = parseRequirementItems(
        'SO *: Windows 7 ou posterior\n\n Processor: 2 GHz\n\n Memória: 4 GB de RAM\n\n DirectX®: 9.0c\n\n'
        ' Hard Drive: 11GB',
      );
      expect(items, const [
        RequirementItem(label: 'Sistema operacional', value: 'Windows 7 ou posterior'),
        RequirementItem(label: 'Processador', value: '2 GHz'),
        RequirementItem(label: 'Memória', value: '4 GB de RAM'),
        RequirementItem(label: 'DirectX', value: '9.0c'),
        RequirementItem(label: 'Armazenamento', value: '11GB'),
      ]);
    });

    test('observações soltas entram sem rótulo, e só o primeiro ":" separa o valor', () {
      final items = parseRequirementItems(
        'Requer um processador e sistema operacional de 64 bits\n\n SO: macOS: 26.4 or later\n'
        ' Veja https://exemplo.com/suporte',
      );
      expect(items, const [
        RequirementItem(label: '', value: 'Requer um processador e sistema operacional de 64 bits'),
        RequirementItem(label: 'Sistema operacional', value: 'macOS: 26.4 or later'),
        RequirementItem(label: '', value: 'Veja https://exemplo.com/suporte'),
      ]);
    });

    test('rótulo desconhecido fica como a Steam escreveu', () {
      expect(parseRequirementItems('Placa VR: Oculus Rift'), const [
        RequirementItem(label: 'Placa VR', value: 'Oculus Rift'),
      ]);
    });
  });

  group('detalhes do jogo', () {
    test('requisitos por plataforma, só as que a Steam informa, na ordem Windows, macOS e Linux', () {
      final details = toGameDetails(
        ApiGameDetailsModel.fromJson(
          _apiGameDetails({
            'minimumWindowsRequirements': 'SO: Windows XP\n\n Memória: 512MB',
            'recommendedWindowsRequirements': '',
            'minimumMacRequirements': '',
            'recommendedMacRequirements': '',
            'minimumLinuxRequirements': 'OS: Ubuntu 12.04',
            'recommendedLinuxRequirements': '',
          }),
        ),
      );
      expect(details.systemRequirements.map((requirements) => requirements.platform), [
        Platform.windows,
        Platform.linux,
      ]);
      expect(details.systemRequirements.first.minimum.last, const RequirementItem(label: 'Memória', value: '512MB'));
      expect(details.systemRequirements.first.recommended, isEmpty);
    });

    test('requisitos de uma plataforma em que o jogo não está disponível ficam de fora', () {
      final details = toGameDetails(
        ApiGameDetailsModel.fromJson(
          _apiGameDetails({
            'platforms': ['windows', 'macos'],
            'minimumWindowsRequirements': 'SO: Windows XP',
            'minimumMacRequirements': 'SO: OS X 10.6.3',
            'minimumLinuxRequirements': 'OS: Ubuntu 12.04',
          }),
        ),
      );
      expect(details.systemRequirements.map((requirements) => requirements.platform), [
        Platform.windows,
        Platform.macos,
      ]);
    });

    test('recursos e acessibilidade pelos ids da API, sem repetir e sem os desconhecidos', () {
      final details = toGameDetails(
        ApiGameDetailsModel.fromJson(
          _apiGameDetails({
            'features': ['single-player', 'vr-support', 'vr-supported', 'recurso-novo'],
            'accessibilityFeatures': ['keyboard-only', 'color-alternatives'],
          }),
        ),
      );
      expect(details.features, [GameFeature.singlePlayer, GameFeature.vrSupport]);
      expect(details.accessibilityFeatures, [
        AccessibilityFeature.keyboardOnly,
        AccessibilityFeature.colorAlternatives,
      ]);
    });

    test('idioma sem informação de interface ou legendas fica nulo, e não "não"', () {
      final details = toGameDetails(
        ApiGameDetailsModel.fromJson(
          _apiGameDetails({
            'languages': [
              {'language': 'Inglês', 'hasInterface': null, 'hasAudio': true, 'hasSubtitles': null},
            ],
          }),
        ),
      );
      final english = details.languages.single;
      expect(english.hasAudio, isTrue);
      expect(english.hasInterface, isNull);
      expect(english.hasSubtitles, isNull);
    });

    test('a classificação do DEJUS aceita o "l" minúsculo da Steam e a faixa de 6 anos', () {
      AgeRating? ratingOf(String? value) =>
          toGameDetails(ApiGameDetailsModel.fromJson(_apiGameDetails({'ageRating': value}))).ageRating;
      expect(ratingOf('l'), AgeRating.free);
      expect(ratingOf('6'), AgeRating.six);
      expect(ratingOf('18'), AgeRating.eighteen);
      expect(ratingOf(null), isNull);
    });
  });

  test('o pedido traz um total por moeda, em centavos', () {
    final order = toOrder(
      ApiOrderModel.fromJson(const {
        'id': 'CAN-1',
        'gameIds': ['1', '2'],
        'paymentMethod': 'pix',
        'createdAt': '',
        'total': null,
        'currency': null,
        'totalsByCurrency': [
          {'currency': 'BRL', 'totalInCents': 2599, 'total': 25.99},
          {'currency': 'USD', 'totalInCents': 1999, 'total': 19.99},
        ],
      }),
      PaymentMethod.pix,
    );
    expect(order.totals, const [
      MoneyAmount(amountInCents: 2599, currencyCode: 'BRL'),
      MoneyAmount(amountInCents: 1999, currencyCode: 'USD'),
    ]);
  });
}
