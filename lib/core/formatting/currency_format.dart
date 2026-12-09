import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

/// 2000 vira "R$ 20,00". Os preços andam em centavos para evitar erros de arredondamento.
String formatPriceInCents(int priceInCents) => _currencyFormatter.format(priceInCents / 100);
