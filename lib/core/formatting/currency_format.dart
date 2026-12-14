import 'package:intl/intl.dart';

/// Código ISO 4217 do real, a moeda da Can.
const String brazilianRealCode = 'BRL';

// No Brasil, o dólar aparece como "US$", para não ser confundido com o "$" de
// outras moedas. Uma moeda fora da lista aparece pelo próprio código ("EUR").
const Map<String, String> _currencySymbols = {'BRL': r'R$', 'USD': r'US$', 'EUR': '€'};

final Map<String, NumberFormat> _formattersByCurrency = {};

/// 2000 vira "R$ 20,00" (ou "US$ 20,00" em dólar). Os preços andam em
/// centavos para evitar erros de arredondamento.
String formatPriceInCents(int priceInCents, {String currencyCode = brazilianRealCode}) {
  final formatter = _formattersByCurrency.putIfAbsent(
    currencyCode,
    () => NumberFormat.currency(locale: 'pt_BR', symbol: _currencySymbols[currencyCode] ?? currencyCode),
  );
  return formatter.format(priceInCents / 100);
}

// Nomes no singular, para frases como "vendido em dólar (US$)".
const Map<String, String> _currencyNames = {'BRL': 'real', 'USD': 'dólar', 'EUR': 'euro'};

/// "USD" vira "dólar (US$)". Uma moeda fora da lista aparece só pelo código.
String describeCurrency(String currencyCode) {
  final symbol = _currencySymbols[currencyCode] ?? currencyCode;
  final name = _currencyNames[currencyCode];
  return name == null ? symbol : '$name ($symbol)';
}
