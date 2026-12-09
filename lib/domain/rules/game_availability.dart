import '../entities/game.dart';
import 'pricing.dart';

/// buy: jogo pago · free: gratuito · unavailable: a loja não informou o preço
/// em reais, então não dá para comprar. Todo jogo da API é uma oferta à venda,
/// então não existe a opção "em breve".
enum PurchaseOption {
  buy,
  free,
  unavailable;

  bool get canBuy => this != unavailable;
}

bool isFreeGame(Game game) => game.currentPriceInCents == 0;

PurchaseOption getPurchaseOption(Game game) {
  if (!hasKnownPrice(game)) {
    return PurchaseOption.unavailable;
  }
  return isFreeGame(game) ? PurchaseOption.free : PurchaseOption.buy;
}
