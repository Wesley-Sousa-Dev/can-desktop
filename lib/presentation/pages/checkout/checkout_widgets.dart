import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/currency_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/order.dart';
import '../../../domain/rules/pricing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/ui/pressable.dart';

enum CheckoutStep {
  cart('Carrinho'),
  payment('Pagamento'),
  confirmation('Confirmação');

  const CheckoutStep(this.label);

  final String label;
}

/// Mostra em que parte da compra a pessoa está (WCAG 2.4.8). A etapa atual é
/// marcada pelo texto e pelo número, e não só pela cor.
class CheckoutSteps extends StatelessWidget {
  const CheckoutSteps({super.key, required this.currentStep});

  final CheckoutStep currentStep;

  @override
  Widget build(BuildContext context) {
    final currentIndex = currentStep.index;
    return Semantics(
      container: true,
      label: 'Etapas da compra',
      // Cada item é lido sozinho, e não fundido num texto só com o rótulo do grupo.
      explicitChildNodes: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          for (final step in CheckoutStep.values) ...[
            Semantics(
              label:
                  '${step.label}${step.index < currentIndex ? ' (concluída)' : ''}${step == currentStep ? ', etapa atual' : ''}',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: step.index < currentIndex
                          ? AppColors.cta
                          : (step == currentStep ? AppColors.primary : Colors.transparent),
                      border: step.index > currentIndex ? Border.all(color: AppColors.borderInput) : null,
                    ),
                    child: step.index < currentIndex
                        ? const Icon(LucideIcons.check, size: 16, color: AppColors.onAccent)
                        : Text(
                            '${step.index + 1}',
                            style: AppTextStyles.small.emphasized.withColor(
                              step == currentStep ? AppColors.title : AppColors.subtitle,
                            ),
                          ),
                  ),
                  Text(
                    step.label,
                    style: step == currentStep
                        ? AppTextStyles.small.emphasized
                        : AppTextStyles.small.withColor(AppColors.subtitle),
                  ),
                ],
              ),
            ),
            if (step != CheckoutStep.values.last) Container(width: 40, height: 1, color: AppColors.borderInput),
          ],
        ],
      ),
    );
  }
}

/// Caixa de totais, como a "Total estimado" do carrinho da Steam.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.games, this.showGameList = false, this.children = const []});

  final List<Game> games;

  /// Lista cada jogo com o preço. O carrinho não precisa, porque já mostra os jogos ao lado.
  final bool showGameList;

  /// Botões e avisos que ficam embaixo do total.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Um total por moeda, sem conversão, como a API cobra: cada valor da
    // coluna da direita ganha uma linha por moeda, com o real primeiro.
    final totals = calculatePriceTotals(games);
    final discountedTotals = totals.where((currencyTotals) => currencyTotals.discountInCents > 0);
    final hasOtherCurrency = totals.any((currencyTotals) => currencyTotals.currencyCode != brazilianRealCode);
    String formatAmounts(Iterable<PriceTotals> totalsToShow, int Function(PriceTotals) amountOf, {String sign = ''}) {
      return [
        for (final currencyTotals in totalsToShow)
          '$sign${formatPriceInCents(amountOf(currencyTotals), currencyCode: currencyTotals.currencyCode)}',
      ].join('\n');
    }

    Widget totalRow(String term, String value, {TextStyle? termStyle, TextStyle? valueStyle}) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 16,
      children: [
        // O rótulo quebra a linha quando falta espaço, como com o texto do Windows ampliado.
        Flexible(child: Text(term, style: termStyle ?? AppTextStyles.medium.withColor(AppColors.subtitle))),
        Text(value, textAlign: TextAlign.right, style: valueStyle ?? AppTextStyles.medium),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Semantics(header: true, child: Text('Resumo do pedido', style: AppTextStyles.xLarge)),
          if (showGameList)
            Container(
              padding: const EdgeInsets.only(bottom: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                spacing: 8,
                children: [
                  for (final game in games)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        Expanded(child: Text(game.title, style: AppTextStyles.small)),
                        Text(
                          game.currentPriceInCents == null
                              ? 'Preço indisponível'
                              : formatPriceInCents(game.currentPriceInCents!, currencyCode: game.currencyCode),
                          style: AppTextStyles.small.withColor(AppColors.subtitle),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              totalRow(
                'Preço cheio (${formatGameCount(games.length)})',
                formatAmounts(totals, (currencyTotals) => currencyTotals.fullPriceInCents),
              ),
              if (discountedTotals.isNotEmpty)
                totalRow(
                  'Descontos',
                  formatAmounts(discountedTotals, (currencyTotals) => currencyTotals.discountInCents, sign: '−'),
                ),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: totalRow(
                  'Total',
                  formatAmounts(totals, (currencyTotals) => currencyTotals.totalInCents),
                  termStyle: AppTextStyles.medium.emphasized,
                  valueStyle: AppTextStyles.large.emphasized,
                ),
              ),
              if (hasOtherCurrency)
                Text(
                  'Jogos vendidos em outra moeda são cobrados nela, sem conversão para o real.',
                  style: AppTextStyles.small.withColor(AppColors.subtitle),
                ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class PaymentMethodOption {
  const PaymentMethodOption(this.method, this.label, this.description, this.icon);

  final PaymentMethod method;
  final String label;
  final String description;
  final IconData icon;
}

const List<PaymentMethodOption> paymentMethodOptions = [
  PaymentMethodOption(PaymentMethod.creditCard, 'Cartão de crédito', 'Aprovação na hora.', LucideIcons.creditCard),
  PaymentMethodOption(
    PaymentMethod.debitCard,
    'Cartão de débito',
    'O valor sai direto da sua conta.',
    LucideIcons.walletCards,
  ),
  PaymentMethodOption(
    PaymentMethod.boleto,
    'Boleto bancário',
    'Pague no app do banco ou em uma lotérica.',
    LucideIcons.barcode,
  ),
  PaymentMethodOption(PaymentMethod.pix, 'Pix', 'Pague com QR Code ou com o código copia e cola.', LucideIcons.qrCode),
  PaymentMethodOption(
    PaymentMethod.bankDeposit,
    'Depósito bancário',
    'Transferência ou depósito na conta da Can.',
    LucideIcons.landmark,
  ),
];

String getPaymentMethodLabel(PaymentMethod method) {
  return paymentMethodOptions.firstWhere((option) => option.method == method).label;
}

/// Grupo de opções em forma de cartões: as setas do teclado trocam a opção,
/// como os botões de rádio, e o cartão inteiro é clicável.
class PaymentMethodField extends StatefulWidget {
  const PaymentMethodField({
    super.key,
    required this.value,
    required this.error,
    required this.onChanged,
    required this.firstOptionFocusNode,
  });

  final PaymentMethod? value;
  final String? error;
  final ValueChanged<PaymentMethod> onChanged;

  /// O resumo de erros leva o foco para a primeira opção.
  final FocusNode firstOptionFocusNode;

  @override
  State<PaymentMethodField> createState() => _PaymentMethodFieldState();
}

class _PaymentMethodFieldState extends State<PaymentMethodField> {
  late final List<FocusNode> _focusNodes = [
    widget.firstOptionFocusNode,
    for (var index = 1; index < paymentMethodOptions.length; index++) FocusNode(debugLabel: 'payment-$index'),
  ];

  @override
  void dispose() {
    for (final focusNode in _focusNodes.skip(1)) {
      focusNode.dispose();
    }
    super.dispose();
  }

  int get _selectedIndex => paymentMethodOptions.indexWhere((option) => option.method == widget.value);

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final isNext = key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowRight;
    final isPrevious = key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowLeft;
    if (!isNext && !isPrevious) {
      return KeyEventResult.ignored;
    }
    final focusedIndex = _focusNodes.indexWhere((focusNode) => focusNode.hasFocus);
    final currentIndex = focusedIndex == -1 ? 0 : focusedIndex;
    final lastIndex = paymentMethodOptions.length - 1;
    final targetIndex = isNext
        ? (currentIndex == lastIndex ? 0 : currentIndex + 1)
        : (currentIndex == 0 ? lastIndex : currentIndex - 1);
    widget.onChanged(paymentMethodOptions[targetIndex].method);
    _focusNodes[targetIndex].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex;
    // Como num grupo de rádios, só a opção marcada (ou a primeira) entra no Tab.
    for (final (index, focusNode) in _focusNodes.indexed) {
      focusNode.skipTraversal = index != (selectedIndex == -1 ? 0 : selectedIndex);
    }
    final hasError = widget.error != null;

    return Semantics(
      container: true,
      label: 'Forma de pagamento, obrigatório',
      hint: widget.error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                text: 'Forma de pagamento',
                children: [TextSpan(text: ' *', style: AppTextStyles.large.withColor(AppColors.errorText))],
              ),
              style: AppTextStyles.large.emphasized,
            ),
          ),
          Text('Escolha como você quer pagar.', style: AppTextStyles.small.withColor(AppColors.subtitle)),
          if (hasError) Padding(padding: const EdgeInsets.only(top: 8), child: FieldErrorText(widget.error!)),
          const SizedBox(height: 16),
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _handleKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 12.0;
                final cardWidth = (constraints.maxWidth - gap) / 2;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (index, option) in paymentMethodOptions.indexed)
                      SizedBox(
                        width: cardWidth,
                        child: _PaymentOptionCard(
                          option: option,
                          isSelected: index == selectedIndex,
                          hasError: hasError,
                          focusNode: _focusNodes[index],
                          onSelected: () => widget.onChanged(option.method),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  const _PaymentOptionCard({
    required this.option,
    required this.isSelected,
    required this.hasError,
    required this.focusNode,
    required this.onSelected,
  });

  final PaymentMethodOption option;
  final bool isSelected;
  final bool hasError;
  final FocusNode focusNode;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: Pressable(
        onPressed: onSelected,
        focusNode: focusNode,
        borderRadius: AppRadii.largeAll,
        semanticLabel: '${option.label}. ${option.description}',
        excludeChildSemantics: true,
        builder: (context, state) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected || state.isHovered ? AppColors.card : AppColors.panel,
            borderRadius: AppRadii.largeAll,
            border: Border.all(
              width: 2,
              color: isSelected ? AppColors.primaryFocus : (hasError ? AppColors.destructive : AppColors.borderInput),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: RadioMark(isSelected: isSelected),
              ),
              Icon(option.icon, size: 24, color: AppColors.primaryFocus),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option.label, style: AppTextStyles.medium.emphasized),
                    Text(option.description, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
