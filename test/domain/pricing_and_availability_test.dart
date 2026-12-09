import 'package:can_desktop/core/formatting/currency_format.dart';
import 'package:can_desktop/domain/rules/game_availability.dart';
import 'package:can_desktop/domain/rules/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures.dart';

void main() {
  group('formatPriceInCents', () {
    test('usa o formato de reais', () {
      // O intl separa o símbolo com um espaço que não quebra (U+00A0), como o navegador.
      expect(formatPriceInCents(2000), 'R\$ 20,00');
      expect(formatPriceInCents(399), 'R\$ 3,99');
    });
  });

  group('calculatePriceTotals', () {
    test('o desconto é a diferença entre o preço cheio e o total', () {
      final totals = calculatePriceTotals([
        buildGame(priceInCents: 7999, currentPriceInCents: 399),
        buildGame(id: '2', priceInCents: 1000, currentPriceInCents: 1000),
      ]);
      expect(totals.fullPriceInCents, 8999);
      expect(totals.totalInCents, 1399);
      expect(totals.discountInCents, 7600);
    });

    test('jogos sem preço não somam nada', () {
      final totals = calculatePriceTotals([buildGame(priceInCents: null, currentPriceInCents: null)]);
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

    test('os rótulos mostram o limite em reais', () {
      expect(PriceLimit.upTo50.label, 'Até R\$ 50,00');
    });
  });

  group('getPurchaseOption', () {
    test('distingue jogo pago, gratuito e sem preço', () {
      expect(getPurchaseOption(buildGame()), PurchaseOption.buy);
      expect(getPurchaseOption(buildGame(priceInCents: 0, currentPriceInCents: 0)), PurchaseOption.free);
      expect(getPurchaseOption(buildGame(priceInCents: null, currentPriceInCents: null)), PurchaseOption.unavailable);
    });
  });
}
