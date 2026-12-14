import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/game/price_tag.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/pressable.dart';
import '../../widgets/ui/status_message.dart';
import '../checkout/checkout_widgets.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => context.read<CreateCollectionGamesCubit>()(context.read<CartCubit>()),
      child: const _CartView(),
    );
  }
}

class _CartView extends StatefulWidget {
  const _CartView();

  @override
  State<_CartView> createState() => _CartViewState();
}

class _CartViewState extends State<_CartView> {
  final Map<String, FocusNode> _titleFocusNodes = {};
  final FocusNode _emptyCartHeadingFocusNode = FocusNode(debugLabel: 'empty-cart');
  String _statusMessage = '';

  FocusNode _titleFocusNodeOf(String gameId) =>
      _titleFocusNodes.putIfAbsent(gameId, () => FocusNode(debugLabel: gameId));

  @override
  void dispose() {
    for (final focusNode in _titleFocusNodes.values) {
      focusNode.dispose();
    }
    _emptyCartHeadingFocusNode.dispose();
    super.dispose();
  }

  // Depois de remover, o foco vai para o jogo seguinte (ou o anterior, se era
  // o último). Com o carrinho vazio, vai para a mensagem de carrinho vazio.
  void _removeGame(Game game, List<Game> cartGames) {
    final gameIndex = cartGames.indexWhere((cartGame) => cartGame.id == game.id);
    final nextFocusedGame = gameIndex + 1 < cartGames.length
        ? cartGames[gameIndex + 1]
        : (gameIndex > 0 ? cartGames[gameIndex - 1] : null);
    setState(() => _statusMessage = '${game.title} foi removido do carrinho.');
    context.read<CartCubit>().remove(game.id).catchError((Object error) {
      if (mounted) {
        setState(
          () => _statusMessage =
              'Não foi possível remover ${game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}',
        );
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      (nextFocusedGame == null ? _emptyCartHeadingFocusNode : _titleFocusNodeOf(nextFocusedGame.id)).requestFocus();
    });
  }

  // A API não tem uma rota para esvaziar o carrinho: cada jogo sai com o próprio DELETE.
  void _removeAllGames(List<Game> cartGames) {
    final cart = context.read<CartCubit>();
    setState(() => _statusMessage = 'Todos os jogos foram removidos do carrinho.');
    Future.wait([for (final game in cartGames) cart.remove(game.id)]).catchError((Object error) {
      if (mounted) {
        setState(
          () => _statusMessage =
              'Não foi possível remover todos os jogos. ${AppException.describe(error, fallback: 'Tente de novo.')}',
        );
      }
      return <void>[];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _emptyCartHeadingFocusNode.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CollectionGamesCubit>().state;
    // O carrinho vem da API depois que a tela abre. Sem esta espera, a tela
    // piscaria "carrinho vazio" antes de carregar.
    if (state.viewState != CollectionViewState.ready) {
      return CollectionPageState(
        viewState: state.viewState,
        title: 'Seu carrinho',
        loadingText: 'Carregando carrinho...',
        signInText: 'O carrinho fica guardado na sua conta. Entre para adicionar jogos e finalizar a compra.',
        onRetry: context.read<CollectionGamesCubit>().retry,
      );
    }

    final cartGames = state.games;
    final Widget content;
    if (cartGames.isEmpty) {
      content = EmptyState(
        icon: LucideIcons.shoppingCart,
        title: 'Seu carrinho está vazio',
        titleFocusNode: _emptyCartHeadingFocusNode,
        message: 'Adicione jogos pela página de cada um ou pela sua lista de desejos.',
        actions: [
          CanButton(
            label: 'Explorar a loja',
            isLink: true,
            horizontalPadding: 16,
            onPressed: () => context.go(AppRoutes.store),
          ),
          CanButton(
            label: 'Ver lista de desejos',
            isLink: true,
            style: CanButtonStyle.secondary,
            horizontalPadding: 16,
            onPressed: () => context.go(AppRoutes.wishlist),
          ),
        ],
      );
    } else {
      final gameList = Semantics(
        container: true,
        label: 'Jogos no carrinho',
        // Cada item é lido sozinho, e não fundido num texto só com o rótulo do grupo.
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            ResultCount(formatGameCount(cartGames.length)),
            for (final game in cartGames)
              _CartItemRow(
                key: ValueKey(game.id),
                game: game,
                titleFocusNode: _titleFocusNodeOf(game.id),
                onRemove: () => _removeGame(game, cartGames),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CanButton(
                  label: 'Continuar comprando',
                  isLink: true,
                  style: CanButtonStyle.textLink,
                  horizontalPadding: 8,
                  leadingIcon: LucideIcons.arrowLeft,
                  onPressed: () => context.go(AppRoutes.store),
                ),
                CanButton(
                  label: 'Remover todos os jogos',
                  style: CanButtonStyle.textLink,
                  horizontalPadding: 8,
                  onPressed: () => _removeAllGames(cartGames),
                ),
              ],
            ),
          ],
        ),
      );
      final summary = OrderSummary(
        games: cartGames,
        children: [
          CanButton(
            label: 'Finalizar compra',
            isLink: true,
            isExpanded: true,
            style: CanButtonStyle.cta,
            onPressed: () => context.go(AppRoutes.checkout),
          ),
        ],
      );
      content = context.isLargeWindow
          ? SplitColumns(leading: gameList, trailing: summary)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [gameList, summary]);
    }

    return PageScaffold(
      title: 'Carrinho',
      gap: 24,
      children: [
        const CheckoutSteps(currentStep: CheckoutStep.cart),
        const PageTitle('Seu carrinho'),
        // Confirmações das ações, anunciadas pelo leitor de tela (WCAG 4.1.3).
        StatusMessage(_statusMessage),
        content,
      ],
    );
  }
}

class _CartItemRow extends StatelessWidget {
  const _CartItemRow({super.key, required this.game, required this.titleFocusNode, required this.onRemove});

  final Game game;
  final FocusNode titleFocusNode;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    void openGame() => context.go(AppRoutes.game(game.id));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          // A capa repete o link do título, então fica fora do teclado e do leitor de tela.
          SizedBox(
            width: 160,
            child: ExcludeSemantics(
              child: Pressable(
                isLink: true,
                isFocusable: false,
                onPressed: openGame,
                builder: (context, state) => ClipRRect(
                  borderRadius: AppRadii.mediumAll,
                  child: GameCover(imageUrl: game.coverImageUrl, isZoomed: state.isHovered),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextLink(
                  label: game.title,
                  style: AppTextStyles.xLarge,
                  color: AppColors.title,
                  hoverColor: AppColors.primaryFocus,
                  isAlwaysUnderlined: false,
                  focusNode: titleFocusNode,
                  onPressed: openGame,
                ),
                Text(game.genreNames, style: AppTextStyles.small.withColor(AppColors.subtitle)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              PriceTag(game: game),
              CanButton(
                label: 'Remover',
                semanticLabel: 'Remover ${game.title} do carrinho',
                style: CanButtonStyle.subtle,
                textStyle: AppTextStyles.small.emphasized,
                horizontalPadding: 8,
                iconSize: 16,
                leadingIcon: LucideIcons.x,
                leadingIconColor: AppColors.destructive,
                onPressed: onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
