import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/currency_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/money.dart';
import '../../../domain/entities/order.dart';
import '../../../domain/rules/stable_sort.dart';
import '../../../domain/usecases/collection_usecases.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/forms/form_feedback.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import 'checkout_widgets.dart';

const String _missingPaymentMethodMessage = 'Escolha uma forma de pagamento para finalizar a compra.';
const String _orderFailedMessage =
    'O pagamento não foi concluído e nada foi cobrado. Confira a forma de pagamento e tente de novo.';

// O pedido recusado pela API (ex.: carrinho mudou em outra janela) traz o
// motivo; uma falha de rede usa a mensagem padrão.
String _describeOrderFailure(Object error) {
  return error is AppException && error.status >= 400 && error.status < 500 ? error.message : _orderFailedMessage;
}

class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => context.read<CreateCollectionGamesCubit>()(context.read<CartCubit>()),
      child: const _CheckoutView(),
    );
  }
}

class _CompletedPurchase {
  const _CompletedPurchase(this.order, this.games);

  final Order order;
  final List<Game> games;
}

class _CheckoutView extends StatefulWidget {
  const _CheckoutView();

  @override
  State<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<_CheckoutView> {
  final FocusNode _errorSummaryFocusNode = FocusNode(debugLabel: 'checkout-error-summary');
  final FocusNode _firstPaymentOptionFocusNode = FocusNode(debugLabel: 'payment-0');
  final FocusNode _submitButtonFocusNode = FocusNode(debugLabel: 'checkout-submit');
  PaymentMethod? _paymentMethod;
  bool _hasTriedToSubmit = false;
  String? _orderError;

  // Jogos sendo comprados. A compra esvazia o carrinho antes da confirmação
  // aparecer; guardar a lista evita que a tela pisque "carrinho vazio" no meio.
  List<Game>? _gamesBeingPurchased;
  _CompletedPurchase? _completedPurchase;

  @override
  void dispose() {
    _errorSummaryFocusNode.dispose();
    _firstPaymentOptionFocusNode.dispose();
    _submitButtonFocusNode.dispose();
    super.dispose();
  }

  void _focusErrorSummary() {
    WidgetsBinding.instance.addPostFrameCallback((_) => focusAndReveal(_errorSummaryFocusNode));
  }

  Future<void> _submit(List<Game> cartGames) async {
    if (_gamesBeingPurchased != null) {
      return;
    }
    final paymentMethod = _paymentMethod;
    if (paymentMethod == null) {
      setState(() {
        _orderError = null;
        _hasTriedToSubmit = true;
      });
      _focusErrorSummary();
      return;
    }

    setState(() {
      _orderError = null;
      _gamesBeingPurchased = cartGames;
    });
    final placeOrder = context.read<PlaceOrder>();
    final collections = <CollectionCubit>[
      context.read<CartCubit>(),
      context.read<WishlistCubit>(),
      context.read<LibraryCubit>(),
    ];
    try {
      final order = await placeOrder(
        OrderRequest(gameIds: [for (final game in cartGames) game.id], paymentMethod: paymentMethod),
      );
      // A API mexeu nas três coleções: a tela passa a mostrar o que ficou salvo lá.
      await Future.wait([for (final collection in collections) collection.reload()]);
      if (mounted) {
        setState(() => _completedPurchase = _CompletedPurchase(order, cartGames));
      }
    } catch (error) {
      // Uma recusa da API ou uma falha de rede chega aqui. Nada foi cobrado.
      if (mounted) {
        setState(() {
          _gamesBeingPurchased = null;
          _orderError = _describeOrderFailure(error);
        });
        _focusErrorSummary();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final completedPurchase = _completedPurchase;
    if (completedPurchase != null && session is SessionSignedIn) {
      return _PurchaseConfirmation(
        order: completedPurchase.order,
        games: completedPurchase.games,
        nickname: session.user.nickname,
      );
    }

    final state = context.watch<CollectionGamesCubit>().state;
    if (state.viewState == CollectionViewState.signedOut) {
      return const _SignInRequired();
    }
    // O carrinho vem da API depois que a tela abre. Durante a compra, a lista
    // guardada segura a tela enquanto o carrinho recarrega.
    if (state.viewState != CollectionViewState.ready && _gamesBeingPurchased == null) {
      return CollectionPageState(
        viewState: state.viewState,
        title: 'Finalizar compra',
        loadingText: 'Carregando seu carrinho...',
        signInText: '',
        onRetry: context.read<CollectionGamesCubit>().retry,
      );
    }

    final checkoutGames = _gamesBeingPurchased ?? state.games;
    final isSubmitting = _gamesBeingPurchased != null;
    if (checkoutGames.isEmpty) {
      return const _EmptyCheckout();
    }

    final paymentMethodError = _hasTriedToSubmit && _paymentMethod == null ? _missingPaymentMethodMessage : null;
    final errorSummaryItems = _orderError != null
        ? [ErrorSummaryItem(message: _orderError!, target: _submitButtonFocusNode)]
        : paymentMethodError != null
        ? [ErrorSummaryItem(message: paymentMethodError, target: _firstPaymentOptionFocusNode)]
        : const <ErrorSummaryItem>[];

    final paymentColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        if (errorSummaryItems.isNotEmpty)
          FormErrorSummary(
            title: _orderError != null ? 'Não foi possível concluir a compra' : 'Falta um passo para finalizar',
            items: errorSummaryItems,
            focusNode: _errorSummaryFocusNode,
          ),
        Text('Campos com * são obrigatórios.', style: AppTextStyles.small.withColor(AppColors.subtitle)),
        PaymentMethodField(
          value: _paymentMethod,
          error: paymentMethodError,
          firstOptionFocusNode: _firstPaymentOptionFocusNode,
          onChanged: (paymentMethod) => setState(() {
            _paymentMethod = paymentMethod;
            _orderError = null;
          }),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(LucideIcons.lockKeyhole, size: 16, color: AppColors.subtitle),
            ),
            Expanded(
              child: Text(
                'O pagamento é feito no ambiente seguro do nosso parceiro de pagamento. Neste projeto ele é '
                'simulado: nenhum valor é cobrado de verdade.',
                style: AppTextStyles.small.withColor(AppColors.subtitle),
              ),
            ),
          ],
        ),
      ],
    );

    // O resumo envolve o botão de compra, logo abaixo do total.
    final summary = OrderSummary(
      games: checkoutGames,
      showGameList: true,
      children: [
        SubmitButton(
          label: 'Finalizar compra',
          loadingLabel: 'Processando pagamento...',
          isLoading: isSubmitting,
          style: CanButtonStyle.cta,
          focusNode: _submitButtonFocusNode,
          onPressed: () => _submit(checkoutGames),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: CanButton(
            label: 'Voltar ao carrinho',
            isLink: true,
            style: CanButtonStyle.textLink,
            horizontalPadding: 8,
            leadingIcon: LucideIcons.arrowLeft,
            onPressed: () => context.go(AppRoutes.cart),
          ),
        ),
      ],
    );

    return PageScaffold(
      title: 'Finalizar compra',
      gap: 24,
      children: [
        const CheckoutSteps(currentStep: CheckoutStep.payment),
        const PageTitle('Finalizar compra'),
        if (context.isLargeWindow)
          SplitColumns(leading: paymentColumn, trailing: summary)
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [paymentColumn, summary]),
      ],
    );
  }
}

class _SignInRequired extends StatelessWidget {
  const _SignInRequired();

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Finalizar compra',
      gap: 24,
      children: [
        const CheckoutSteps(currentStep: CheckoutStep.payment),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              const PageTitle('Entre para finalizar a compra', isUpperCase: false),
              Text(
                'O carrinho e os jogos comprados ficam na sua conta. Entre para escolher os jogos e finalizar a compra.',
                style: AppTextStyles.medium,
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  CanButton(
                    label: 'Entrar',
                    isLink: true,
                    onPressed: () => context.go(AppRoutes.loginThenReturnTo(AppRoutes.checkout)),
                  ),
                  CanButton(
                    label: 'Criar conta',
                    isLink: true,
                    style: CanButtonStyle.secondary,
                    onPressed: () => context.go(AppRoutes.signupThenReturnTo(AppRoutes.checkout)),
                  ),
                ],
              ),
              CanButton(
                label: 'Voltar ao carrinho',
                isLink: true,
                style: CanButtonStyle.textLink,
                horizontalPadding: 8,
                leadingIcon: LucideIcons.arrowLeft,
                onPressed: () => context.go(AppRoutes.cart),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyCheckout extends StatelessWidget {
  const _EmptyCheckout();

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Finalizar compra',
      gap: 24,
      children: [
        const CheckoutSteps(currentStep: CheckoutStep.payment),
        EmptyState(
          icon: LucideIcons.shoppingCart,
          title: 'Não há jogos para comprar',
          message: 'Seu carrinho está vazio. Escolha um jogo na loja para continuar.',
          actions: [CanButton(label: 'Explorar a loja', isLink: true, onPressed: () => context.go(AppRoutes.store))],
        ),
      ],
    );
  }
}

class _PurchaseConfirmation extends StatefulWidget {
  const _PurchaseConfirmation({required this.order, required this.games, required this.nickname});

  final Order order;
  final List<Game> games;
  final String nickname;

  @override
  State<_PurchaseConfirmation> createState() => _PurchaseConfirmationState();
}

class _PurchaseConfirmationState extends State<_PurchaseConfirmation> {
  final FocusNode _headingFocusNode = FocusNode(debugLabel: 'purchase-confirmation');

  @override
  void initState() {
    super.initState();
    // O conteúdo da tela muda por completo: o foco vai para o título uma vez.
    WidgetsBinding.instance.addPostFrameCallback((_) => _headingFocusNode.requestFocus());
  }

  @override
  void dispose() {
    _headingFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget orderDetail(String term, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(term.toUpperCase(), style: AppTextStyles.small.trackingWide.withColor(AppColors.subtitle)),
          Text(value, style: AppTextStyles.medium.emphasized),
        ],
      ),
    );

    return PageScaffold(
      title: 'Compra concluída',
      maxWidth: 768,
      gap: 24,
      children: [
        const CheckoutSteps(currentStep: CheckoutStep.confirmation),
        Container(
          padding: const EdgeInsets.all(32),
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.strong,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              const Icon(LucideIcons.circleCheckBig, size: 48, color: AppColors.cta),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Focus(
                    focusNode: _headingFocusNode,
                    child: PageTitle('Obrigado pela compra, ${widget.nickname}!', isUpperCase: false),
                  ),
                  Text(
                    'Pagamento aprovado. Pode abrir a lata: os jogos já estão na sua biblioteca.',
                    style: AppTextStyles.medium,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(color: AppColors.card, borderRadius: AppRadii.mediumAll),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    orderDetail('Pedido', widget.order.id),
                    orderDetail('Pagamento', getPaymentMethodLabel(widget.order.paymentMethod)),
                    // O total exibido é o que a API cobrou no pedido, um por moeda.
                    orderDetail('Total', _formatOrderTotals(widget.order.totals)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Jogos adicionados à biblioteca', style: AppTextStyles.large.emphasized),
                  ),
                  CanGrid(
                    columns: 2,
                    columnGap: 12,
                    rowGap: 12,
                    children: [
                      for (final game in widget.games)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(color: AppColors.card, borderRadius: AppRadii.mediumAll),
                          child: Row(
                            spacing: 12,
                            children: [
                              SizedBox(
                                width: 96,
                                child: ClipRRect(
                                  borderRadius: AppRadii.smallAll,
                                  child: GameCover(imageUrl: game.coverImageUrl),
                                ),
                              ),
                              Expanded(child: Text(game.title, style: AppTextStyles.medium.emphasized)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  CanButton(
                    label: 'Ir para a biblioteca',
                    isLink: true,
                    onPressed: () => context.go(AppRoutes.library),
                  ),
                  CanButton(
                    label: 'Continuar comprando',
                    isLink: true,
                    style: CanButtonStyle.secondary,
                    onPressed: () => context.go(AppRoutes.store),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "R$ 6,64", ou "R$ 6,64 + US$ 1,49" quando o pedido tem jogos em mais de
/// uma moeda. A API manda as moedas na ordem do carrinho; o real vem primeiro,
/// como no resumo do pedido.
String _formatOrderTotals(List<MoneyAmount> totals) {
  if (totals.isEmpty) {
    return formatPriceInCents(0);
  }
  final realFirst = stableSorted(
    totals,
    (first, second) =>
        (first.currencyCode == brazilianRealCode ? 0 : 1).compareTo(second.currencyCode == brazilianRealCode ? 0 : 1),
  );
  return realFirst
      .map((total) => formatPriceInCents(total.amountInCents, currencyCode: total.currencyCode))
      .join(' + ');
}
