import 'package:equatable/equatable.dart';

/// Quantia em centavos de uma moeda. A Can não converte moedas: cada uma soma separada.
class MoneyAmount extends Equatable {
  const MoneyAmount({required this.amountInCents, required this.currencyCode});

  final int amountInCents;

  /// Código ISO 4217, como "BRL" ou "USD".
  final String currencyCode;

  @override
  List<Object?> get props => [amountInCents, currencyCode];
}
