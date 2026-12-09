import '../../core/formatting/currency_format.dart';
import '../entities/game.dart';

/// Jogos sem preço em reais não podem ser comprados: a API recusaria o pedido.
bool hasKnownPrice(Game game) => game.priceInCents != null && game.currentPriceInCents != null;

class PriceTotals {
  const PriceTotals({required this.fullPriceInCents, required this.discountInCents, required this.totalInCents});

  final int fullPriceInCents;
  final int discountInCents;
  final int totalInCents;
}

// O desconto é a diferença entre os totais, com os preços que a loja informou,
// para o total bater com o que a API cobra no pedido.
PriceTotals calculatePriceTotals(Iterable<Game> games) {
  var fullPriceInCents = 0;
  var totalInCents = 0;
  for (final game in games) {
    fullPriceInCents += game.priceInCents ?? 0;
    totalInCents += game.currentPriceInCents ?? 0;
  }
  return PriceTotals(
    fullPriceInCents: fullPriceInCents,
    discountInCents: fullPriceInCents - totalInCents,
    totalInCents: totalInCents,
  );
}

/// Preço que a pessoa paga hoje. Sem preço conhecido, vai para o fim de qualquer ordem por preço.
num getCurrentPriceInCents(Game game) => game.currentPriceInCents ?? double.infinity;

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
  return maxPriceInCents == null || getCurrentPriceInCents(game) <= maxPriceInCents;
}
