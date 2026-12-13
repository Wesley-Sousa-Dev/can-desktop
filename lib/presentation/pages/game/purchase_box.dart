import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/currency_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/rules/game_availability.dart';
import '../../../domain/rules/pricing.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/game/price_tag.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/filled_icons.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/status_message.dart';

/// Caixa de compra: preço, carrinho e lista de desejos. As mudanças aparecem
/// na hora e são desfeitas se a API recusar, com um aviso explicando o motivo.
class PurchaseBox extends StatefulWidget {
  const PurchaseBox({super.key, required this.game, required this.purchaseOption});

  final GameDetails game;
  final PurchaseOption purchaseOption;

  @override
  State<PurchaseBox> createState() => _PurchaseBoxState();
}

class _PurchaseBoxState extends State<PurchaseBox> {
  final FocusNode _completedActionFocusNode = FocusNode(debugLabel: 'completed-action');
  String _statusMessage = '';

  GameDetails get _game => widget.game;

  @override
  void dispose() {
    _completedActionFocusNode.dispose();
    super.dispose();
  }

  // O botão some e dá lugar ao link "No carrinho". Sem levar o foco para o
  // link novo, o teclado voltaria ao início da tela.
  void _addToCart() {
    setState(() => _statusMessage = '${_game.title} foi adicionado ao carrinho.');
    context.read<CartCubit>().add(_game).catchError((Object error) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Não foi possível adicionar ${_game.title} ao carrinho. ${AppException.describe(error)}';
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _completedActionFocusNode.requestFocus());
  }

  void _toggleWishlist(bool isWishlisted) {
    final wishlist = context.read<WishlistCubit>();
    final request = isWishlisted ? wishlist.remove(_game.id) : wishlist.add(_game);
    setState(() {
      _statusMessage = isWishlisted
          ? '${_game.title} foi removido da lista de desejos.'
          : '${_game.title} foi adicionado à lista de desejos.';
    });
    request.catchError((Object error) {
      if (mounted) {
        setState(
          () => _statusMessage = 'Não foi possível atualizar a lista de desejos. ${AppException.describe(error)}',
        );
      }
    });
  }

  List<Widget> _buildSignedInActions({required bool isInLibrary, required bool isInCart, required bool isWishlisted}) {
    // Jogo já comprado: não faz sentido comprar de novo.
    if (isInLibrary) {
      return [
        CanButton(
          label: 'Na biblioteca: ver biblioteca',
          isLink: true,
          style: CanButtonStyle.done,
          leading: const Icon(LucideIcons.check, size: 20, color: AppColors.cta),
          focusNode: _completedActionFocusNode,
          onPressed: () => context.go(AppRoutes.library),
        ),
      ];
    }
    return [
      if (widget.purchaseOption.canBuy)
        isInCart
            ? CanButton(
                label: 'No carrinho: ver carrinho',
                isLink: true,
                style: CanButtonStyle.done,
                leading: const Icon(LucideIcons.check, size: 20, color: AppColors.cta),
                focusNode: _completedActionFocusNode,
                onPressed: () => context.go(AppRoutes.cart),
              )
            : CanButton(
                label: 'Adicionar ao carrinho',
                style: CanButtonStyle.cta,
                leadingIcon: LucideIcons.shoppingCart,
                onPressed: _addToCart,
              ),
      // Botão de alternância: o leitor de tela ouve se o jogo já está na lista.
      CanButton(
        label: 'Lista de desejos',
        isToggled: isWishlisted,
        style: CanButtonStyle(
          background: isWishlisted ? AppColors.card : null,
          hoverBackground: AppColors.card,
          foreground: AppColors.title,
          borderColor: isWishlisted ? AppColors.primaryFocus : AppColors.borderInput,
        ),
        leading: isWishlisted
            ? const FilledHeartIcon(color: AppColors.primaryFocus)
            : const Icon(LucideIcons.heart, size: 20, color: AppColors.title),
        onPressed: () => _toggleWishlist(isWishlisted),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final isInCart = context.select<CartCubit, bool>((cart) => cart.state.contains(_game.id));
    final isWishlisted = context.select<WishlistCubit, bool>((wishlist) => wishlist.state.contains(_game.id));
    final isInLibrary = context.select<LibraryCubit, bool>((library) => library.state.contains(_game.id));
    final canBuy = widget.purchaseOption.canBuy;
    final platformNames = formatConjunctionList([for (final platform in _game.platforms) platform.displayName]);

    // Um jogo já comprado não deve continuar dizendo "Comprar".
    final heading = isInLibrary
        ? 'Você já tem ${_game.title}'
        : switch (widget.purchaseOption) {
            PurchaseOption.buy => 'Comprar ${_game.title}',
            PurchaseOption.free => 'Obter ${_game.title}',
            PurchaseOption.unavailable => '${_game.title} está sem preço no momento',
          };

    final actions = <Widget>[
      if (canBuy && !isInLibrary)
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: PriceTag(game: _game),
        ),
      if (session is SessionSignedIn)
        ..._buildSignedInActions(isInLibrary: isInLibrary, isInCart: isInCart, isWishlisted: isWishlisted)
      else
        // Carrinho e lista de desejos ficam na conta. Depois de entrar, a pessoa volta para cá.
        CanButton(
          label: canBuy ? 'Entre para comprar' : 'Entre para salvar na lista de desejos',
          isLink: true,
          style: canBuy ? CanButtonStyle.cta : CanButtonStyle.secondary,
          leadingIcon: LucideIcons.logIn,
          onPressed: () => context.go(AppRoutes.loginThenReturnTo(currentLocationOf(context))),
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(heading, style: AppTextStyles.xLarge)),
          if (_game.platforms.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Disponível para $platformNames', style: AppTextStyles.small.withColor(AppColors.subtitle)),
            ),
          if (widget.purchaseOption == PurchaseOption.unavailable)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'A loja não informou o preço deste jogo, então ele ainda não pode ser comprado.',
                style: AppTextStyles.medium,
              ),
            )
          // Sem o preço da Steam brasileira, a API usa o da CheapShark, em
          // dólar, e cobra sem converter: a pessoa precisa saber disso antes.
          else if (!isPricedInReais(_game))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Este jogo é vendido em ${describeCurrency(_game.currencyCode)}, sem conversão para o real.',
                style: AppTextStyles.medium,
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: actions,
          ),
          const SizedBox(height: 12),
          // Mensagem de status: o leitor de tela anuncia sem tirar o foco do lugar.
          StatusMessage(_statusMessage, style: AppTextStyles.small.withColor(AppColors.subtitle)),
        ],
      ),
    );
  }
}
