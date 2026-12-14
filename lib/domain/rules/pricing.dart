import '../../core/formatting/currency_format.dart';
import '../entities/game.dart';
import 'stable_sort.dart';

/// Jogos sem preço não podem ser comprados: a API recusaria o carrinho.
bool hasKnownPrice(Game game) => game.priceInCents != null && game.currentPriceInCents != null;

/// Os filtros e as vitrines de preço da Can são em reais, e a API não converte moedas.
bool isPricedInReais(Game game) => game.currencyCode == brazilianRealCode;

/// Totais de uma moeda: preço cheio, desconto e total a pagar, em centavos dela.
class PriceTotals {
  const PriceTotals({
    required this.currencyCode,
    required this.fullPriceInCents,
    required this.discountInCents,
    required this.totalInCents,
  });

  final String currencyCode;
  final int fullPriceInCents;
  final int discountInCents;
  final int totalInCents;
}

// Sem conversão de moedas, como a API faz no pedido: um carrinho com jogos em
// reais e em dólares tem um total em cada moeda. O desconto é a diferença
// entre os totais, para o total bater com o que a API cobra.
/// Totais por moeda, com o real primeiro. Sem nenhum jogo com preço, devolve
/// um total zerado em reais, para o resumo do pedido sempre ter o que mostrar.
List<PriceTotals> calculatePriceTotals(Iterable<Game> games) {
  final fullPricesByCurrency = <String, int>{};
  final totalsByCurrency = <String, int>{};
  for (final game in games) {
    final fullPriceInCents = game.priceInCents;
    final currentPriceInCents = game.currentPriceInCents;
    if (fullPriceInCents == null || currentPriceInCents == null) {
      continue;
    }
    fullPricesByCurrency.update(game.currencyCode, (sum) => sum + fullPriceInCents, ifAbsent: () => fullPriceInCents);
    totalsByCurrency.update(game.currencyCode, (sum) => sum + currentPriceInCents, ifAbsent: () => currentPriceInCents);
  }
  if (fullPricesByCurrency.isEmpty) {
    return const [
      PriceTotals(currencyCode: brazilianRealCode, fullPriceInCents: 0, discountInCents: 0, totalInCents: 0),
    ];
  }
  final currencyCodes = stableSorted(
    fullPricesByCurrency.keys,
    (first, second) => _realFirst(first).compareTo(_realFirst(second)),
  );
  return [
    for (final currencyCode in currencyCodes)
      PriceTotals(
        currencyCode: currencyCode,
        fullPriceInCents: fullPricesByCurrency[currencyCode]!,
        discountInCents: fullPricesByCurrency[currencyCode]! - totalsByCurrency[currencyCode]!,
        totalInCents: totalsByCurrency[currencyCode]!,
      ),
  ];
}

int _realFirst(String currencyCode) => currencyCode == brazilianRealCode ? 0 : 1;

/// Preço que a pessoa paga hoje, em centavos de real, para comparar e filtrar.
/// Sem preço em reais (desconhecido ou em outra moeda) vale infinito: o jogo
/// vai para o fim das ordens por preço e fica fora dos limites "Até R$ X".
num getComparablePriceInCents(Game game) {
  final currentPriceInCents = game.currentPriceInCents;
  return currentPriceInCents != null && isPricedInReais(game) ? currentPriceInCents : double.infinity;
}

enum PriceLimit {
  any(null, 'Qualquer preço'),
  free(0, 'Só gratuitos'),
  upTo20(2000, null),
  upTo50(5000, null),
  upTo100(10000, null);

  const PriceLimit(this.maxPriceInCents, this._fixedLabel);

  final int? maxPriceInCents;
  final String? _fixedLabel;

  String get label => _fixedLabel ?? 'Até ${formatPriceInCents(maxPriceInCents!)}';
}

/// O filtro "Preço máximo" olha o preço com desconto, que é o que a pessoa paga.
bool isWithinPriceLimit(Game game, PriceLimit priceLimit) {
  final maxPriceInCents = priceLimit.maxPriceInCents;
  return maxPriceInCents == null || getComparablePriceInCents(game) <= maxPriceInCents;
}
