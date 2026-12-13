import 'package:equatable/equatable.dart';

import 'money.dart';

enum PaymentMethod {
  creditCard('credit-card'),
  debitCard('debit-card'),
  boleto('boleto'),
  pix('pix'),
  bankDeposit('bank-deposit');

  const PaymentMethod(this.apiValue);

  final String apiValue;

  static PaymentMethod? fromApiValue(String value) {
    for (final method in values) {
      if (method.apiValue == value) {
        return method;
      }
    }
    return null;
  }
}

/// Corpo do pedido enviado ao finalizar a compra (POST /orders).
class OrderRequest extends Equatable {
  const OrderRequest({required this.gameIds, required this.paymentMethod});

  final List<String> gameIds;
  final PaymentMethod paymentMethod;

  @override
  List<Object?> get props => [gameIds, paymentMethod];
}

/// Pedido criado pela API, já com o pagamento aprovado pelo parceiro.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.gameIds,
    required this.paymentMethod,
    required this.createdAt,
    required this.totals,
  });

  /// Código curto para a pessoa citar no suporte, como "CAN-M3X9K2".
  final String id;
  final List<String> gameIds;
  final PaymentMethod paymentMethod;
  final String createdAt;

  /// Total cobrado em cada moeda do carrinho, calculado pela API com os preços
  /// guardados nele. Ela não converte moedas: um pedido só em reais tem um item.
  final List<MoneyAmount> totals;

  @override
  List<Object?> get props => [id, gameIds, paymentMethod, createdAt, totals];
}
