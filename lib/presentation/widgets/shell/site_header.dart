import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../ui/badges.dart';
import '../ui/buttons.dart';
import '../ui/pressable.dart';

class NavigationLink {
  const NavigationLink(this.path, this.label);

  final String path;
  final String label;
}

const List<NavigationLink> primaryNavigationLinks = [
  NavigationLink(AppRoutes.store, 'Loja'),
  NavigationLink(AppRoutes.library, 'Biblioteca'),
  NavigationLink(AppRoutes.wishlist, 'Lista de desejos'),
];

/// Emblema da lata com o nome "Can" ao lado. A imagem é decorativa: o nome já aparece em texto.
class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Image.asset('assets/brand/can-emblem.png', width: 40, height: 40, excludeFromSemantics: true),
        Text('CAN', style: AppTextStyles.xLarge.trackingWider),
      ],
    );
  }
}

/// Cabeçalho da Can: logo, navegação principal, carrinho e conta.
class SiteHeader extends StatelessWidget {
  const SiteHeader({super.key, required this.currentPath});

  /// Caminho da tela atual, para marcar o item da navegação.
  final String currentPath;

  @override
  Widget build(BuildContext context) {
    final logo = Pressable(
      isLink: true,
      semanticLabel: 'Can, página inicial',
      excludeChildSemantics: true,
      onPressed: () => context.go(AppRoutes.store),
      builder: (context, state) => const SizedBox(height: AppSizes.minTarget, child: Logo()),
    );
    // Com o texto do Windows bem ampliado (WCAG 1.4.4), os itens não cabem numa
    // linha e quebram para a de baixo, como o site se reorganiza com o zoom.
    // No tamanho normal, fica tudo numa linha, e o apelido encolhe se faltar espaço.
    final hasLargeText = MediaQuery.textScalerOf(context).scale(_baseFontSize) > _baseFontSize * _largeTextScale;
    final Widget content = hasLargeText
        ? Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  logo,
                  _PrimaryNavigation(currentPath: currentPath, wraps: true),
                ],
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CartLink(),
                  SizedBox(width: 8),
                  Flexible(child: _AccountLink()),
                ],
              ),
            ],
          )
        : Row(
            children: [
              logo,
              SizedBox(width: context.isLargeWindow ? 32 : 16),
              _PrimaryNavigation(currentPath: currentPath),
              const Spacer(),
              const _CartLink(),
              const SizedBox(width: 8),
              // O apelido pode ter até 20 caracteres: na janela de 800 px, ele
              // encolhe com reticências em vez de empurrar o cabeçalho para fora.
              const Flexible(child: _AccountLink()),
            ],
          );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.panel,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding, vertical: 8),
            child: content,
          ),
        ),
      ),
    );
  }
}

// A partir de 125% do tamanho do texto, o cabeçalho pode quebrar a linha.
const double _baseFontSize = 16;
const double _largeTextScale = 1.25;

class _PrimaryNavigation extends StatelessWidget {
  const _PrimaryNavigation({required this.currentPath, this.wraps = false});

  final String currentPath;

  /// Com o texto ampliado, os itens quebram a linha em vez de ficarem lado a lado.
  final bool wraps;

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final link in primaryNavigationLinks)
        NavigationItem(
          label: link.label,
          isCurrentPage: currentPath == link.path,
          onPressed: () => context.go(link.path),
        ),
    ];
    return Semantics(
      container: true,
      label: 'Principal',
      child: wraps ? Wrap(spacing: 4, children: items) : Row(spacing: 4, children: items),
    );
  }
}

/// Item de navegação em maiúsculas. A tela atual é marcada com sublinhado, e
/// não só pela cor (WCAG 1.4.1).
class NavigationItem extends StatelessWidget {
  const NavigationItem({
    super.key,
    required this.label,
    required this.isCurrentPage,
    required this.onPressed,
    this.textStyle,
  });

  final String label;
  final bool isCurrentPage;
  final VoidCallback onPressed;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final baseStyle = (textStyle ?? AppTextStyles.medium).emphasized.trackingWide;
    return Pressable(
      isLink: true,
      isSelected: isCurrentPage,
      onPressed: onPressed,
      builder: (context, state) {
        final textColor = isCurrentPage || state.isHovered ? AppColors.title : AppColors.subtitle;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: state.isHovered ? AppColors.card : Colors.transparent,
            borderRadius: AppRadii.mediumAll,
          ),
          child: Center(
            widthFactor: 1,
            child: UnderlinedText(
              label.toUpperCase(),
              style: baseStyle.withColor(textColor),
              isUnderlined: isCurrentPage,
            ),
          ),
        );
      },
    );
  }
}

/// Texto com um sublinhado grosso e afastado, como o "underline-offset-8" do site.
class UnderlinedText extends StatelessWidget {
  const UnderlinedText(this.text, {super.key, required this.style, required this.isUnderlined});

  final String text;
  final TextStyle style;
  final bool isUnderlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isUnderlined ? AppColors.primaryFocus : Colors.transparent, width: 2)),
      ),
      child: Text(text, style: style),
    );
  }
}

class _CartLink extends StatelessWidget {
  const _CartLink();

  @override
  Widget build(BuildContext context) {
    final itemCount = context.select<CartCubit, int>((cart) => cart.state.entries.length);
    return Pressable(
      isLink: true,
      semanticLabel: itemCount == 0 ? 'Carrinho' : 'Carrinho, $itemCount ${itemCount == 1 ? 'item' : 'itens'}',
      excludeChildSemantics: true,
      onPressed: () => context.go(AppRoutes.cart),
      builder: (context, state) {
        final color = state.isHovered ? AppColors.title : AppColors.subtitle;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: AppSizes.minTarget, minWidth: AppSizes.minTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: state.isHovered ? AppColors.card : Colors.transparent,
            borderRadius: AppRadii.mediumAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(LucideIcons.shoppingCart, size: 20, color: color),
              Text('Carrinho', style: AppTextStyles.medium.withColor(color)),
              if (itemCount > 0) CountBadge(count: itemCount),
            ],
          ),
        );
      },
    );
  }
}

// "Entrar" para visitantes; avatar e apelido para quem já entrou na conta.
// Enquanto a sessão carrega, mostra "Entrar", que é o caso mais comum.
class _AccountLink extends StatelessWidget {
  const _AccountLink();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    if (session is! SessionSignedIn) {
      return CanButton(
        label: 'Entrar',
        isLink: true,
        horizontalPadding: 16,
        onPressed: () => context.go(AppRoutes.login),
      );
    }
    final user = session.user;
    return Pressable(
      isLink: true,
      semanticLabel: '${user.nickname}: meu perfil',
      excludeChildSemantics: true,
      onPressed: () => context.go(AppRoutes.profile),
      builder: (context, state) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: state.isHovered ? AppColors.card : Colors.transparent,
          borderRadius: AppRadii.mediumAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Avatar(fullName: user.fullName, size: AvatarSize.small),
            Flexible(
              child: Text(
                user.nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.medium.emphasized,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
