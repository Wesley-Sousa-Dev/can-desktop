import 'package:can_desktop/core/formatting/currency_format.dart';
import 'package:can_desktop/domain/rules/catalog_rules.dart';
import 'package:can_desktop/domain/rules/game_availability.dart';
import 'package:can_desktop/domain/rules/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

void main() {
  group('formatPriceInCents', () {
    test('usa o formato de reais', () {
      // O intl separa o símbolo com um espaço que não quebra (U+00A0), como o navegador.
      expect(formatPriceInCents(2000), 'R\$\u00A020,00');
      expect(formatPriceInCents(399), 'R\$\u00A03,99');
    });

    test('mostra o dólar como "US\$", para não confundir com outras moedas', () {
      expect(formatPriceInCents(149, currencyCode: 'USD'), 'US\$\u00A01,49');
      expect(describeCurrency('USD'), 'dólar (US\$)');
    });
  });

  group('calculatePriceTotals', () {
    test('o desconto é a diferença entre o preço cheio e o total', () {
      final totals = calculatePriceTotals([
        buildGame(priceInCents: 7999, currentPriceInCents: 399),
        buildGame(id: '2', priceInCents: 1000, currentPriceInCents: 1000),
      ]).single;
      expect(totals.currencyCode, 'BRL');
      expect(totals.fullPriceInCents, 8999);
      expect(totals.totalInCents, 1399);
      expect(totals.discountInCents, 7600);
    });

    test('soma cada moeda separada, sem conversão, com o real primeiro', () {
      final totals = calculatePriceTotals([
        buildGame(priceInCents: 1499, currentPriceInCents: 149, currencyCode: 'USD'),
        buildGame(id: '2', priceInCents: 3649, currentPriceInCents: 364),
        buildGame(id: '3', priceInCents: 500, currentPriceInCents: 500, currencyCode: 'USD'),
      ]);
      expect(totals.map((currencyTotals) => currencyTotals.currencyCode), ['BRL', 'USD']);
      expect(totals.last.totalInCents, 649);
      expect(totals.last.discountInCents, 1350);
    });

    test('sem jogos com preço, devolve um total zerado em reais', () {
      final totals = calculatePriceTotals([buildGame(priceInCents: null, currentPriceInCents: null)]).single;
      expect(totals.currencyCode, 'BRL');
      expect(totals.totalInCents, 0);
    });
  });

  group('isWithinPriceLimit', () {
    test('olha o preço com desconto', () {
      final game = buildGame(priceInCents: 6000, currentPriceInCents: 1500);
      expect(isWithinPriceLimit(game, PriceLimit.upTo20), isTrue);
      expect(isWithinPriceLimit(game, PriceLimit.free), isFalse);
    });

    test('jogo sem preço só passa em "Qualquer preço"', () {
      final game = buildGame(priceInCents: null, currentPriceInCents: null);
      expect(isWithinPriceLimit(game, PriceLimit.any), isTrue);
      expect(isWithinPriceLimit(game, PriceLimit.upTo100), isFalse);
    });

    test('jogo em dólar só passa em "Qualquer preço", porque os limites são em reais', () {
      final game = buildGame(priceInCents: 149, currentPriceInCents: 149, currencyCode: 'USD');
      expect(isWithinPriceLimit(game, PriceLimit.any), isTrue);
      expect(isWithinPriceLimit(game, PriceLimit.upTo20), isFalse);
    });

    test('os rótulos mostram o limite em reais', () {
      expect(PriceLimit.upTo50.label, 'Até R\$\u00A050,00');
    });
  });

  group('preço em outra moeda nas vitrines e ordens', () {
    final cheapInDollars = buildGame(id: 'usd', priceInCents: 149, currentPriceInCents: 149, currencyCode: 'USD');
    final cheapInReais = buildGame(id: 'brl', priceInCents: 999, currentPriceInCents: 999);

    test('vai para o fim da ordem "Menor preço"', () {
      final sorted = sortCatalog([cheapInDollars, cheapInReais], CatalogSortOrder.lowestPrice);
      expect(sorted.map((game) => game.id), ['brl', 'usd']);
    });

    test('não entra na vitrine "Até R\$ 20"', () {
      expect(selectBudgetGames([cheapInDollars, cheapInReais]).map((game) => game.id), ['brl']);
    });
  });

  group('getPurchaseOption', () {
    test('distingue jogo pago, gratuito e sem preço', () {
      expect(getPurchaseOption(buildGame()), PurchaseOption.buy);
      expect(getPurchaseOption(buildGame(priceInCents: 0, currentPriceInCents: 0)), PurchaseOption.free);
      expect(getPurchaseOption(buildGame(priceInCents: null, currentPriceInCents: null)), PurchaseOption.unavailable);
    });

    test('jogo em dólar pode ser comprado: a API aceita e cobra em dólar', () {
      expect(getPurchaseOption(buildGame(currencyCode: 'USD')), PurchaseOption.buy);
    });
  });
}
