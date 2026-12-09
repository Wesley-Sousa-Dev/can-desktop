import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import 'pressable.dart';

/// Aparência de um botão em repouso e com o mouse em cima (ou foco do teclado).
class CanButtonStyle {
  const CanButtonStyle({
    this.background,
    this.hoverBackground,
    required this.foreground,
    this.hoverForeground,
    this.borderColor,
    this.borderWidth = 1,
    this.underlineOnHover = false,
    this.alwaysUnderlined = false,
    this.shadow,
    this.hoverShadow,
    this.borderRadius = AppRadii.mediumAll,
  });

  final Color? background;
  final Color? hoverBackground;
  final Color foreground;
  final Color? hoverForeground;
  final Color? borderColor;
  final double borderWidth;
  final bool underlineOnHover;
  final bool alwaysUnderlined;
  final List<BoxShadow>? shadow;
  final List<BoxShadow>? hoverShadow;
  final BorderRadius borderRadius;

  /// bg-primary, texto claro, hover mais escuro. Ação principal da tela.
  static const CanButtonStyle primary = CanButtonStyle(
    background: AppColors.primary,
    hoverBackground: AppColors.primaryHover,
    foreground: AppColors.title,
  );

  /// Borda cinza e fundo transparente: ações secundárias.
  static const CanButtonStyle secondary = CanButtonStyle(
    hoverBackground: AppColors.card,
    foreground: AppColors.title,
    borderColor: AppColors.borderInput,
  );

  /// Verde de chamada para ação, com texto escuro (texto claro ficaria abaixo de 4,5:1).
  static const CanButtonStyle cta = CanButtonStyle(
    background: AppColors.cta,
    foreground: AppColors.onAccent,
    underlineOnHover: true,
    shadow: AppShadows.soft,
    hoverShadow: AppShadows.strong,
  );

  /// Ação concluída: "No carrinho", "Na biblioteca".
  static const CanButtonStyle done = CanButtonStyle(
    hoverBackground: AppColors.card,
    foreground: AppColors.title,
    borderColor: AppColors.cta,
    underlineOnHover: true,
  );

  /// Confirmação de uma ação que não dá para desfazer.
  static const CanButtonStyle destructive = CanButtonStyle(
    background: AppColors.destructive,
    foreground: AppColors.onAccent,
    underlineOnHover: true,
    shadow: AppShadows.soft,
  );

  /// Abre a confirmação de uma ação destrutiva.
  static const CanButtonStyle destructiveOutline = CanButtonStyle(
    hoverBackground: AppColors.card,
    foreground: AppColors.title,
    borderColor: AppColors.destructive,
  );

  /// Texto discreto que ganha fundo no hover, como o "Remover".
  static const CanButtonStyle subtle = CanButtonStyle(
    hoverBackground: AppColors.panel,
    foreground: AppColors.subtitle,
    hoverForeground: AppColors.title,
  );

  /// Ação em forma de link sublinhado: "Limpar filtros", "Continuar comprando".
  static const CanButtonStyle textLink = CanButtonStyle(
    foreground: AppColors.primaryFocus,
    hoverForeground: AppColors.title,
    alwaysUnderlined: true,
  );
}

/// Botão ou link com o visual dos botões do site: altura mínima de 44 px,
/// texto Roboto 500 e ícone opcional de 20 px.
class CanButton extends StatelessWidget {
  const CanButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = CanButtonStyle.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.leadingIconColor,
    this.iconSize = 20,
    this.isLink = false,
    this.isExpanded = false,
    this.isEnabled = true,
    this.isToggled,
    this.horizontalPadding = 20,
    this.textStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final CanButtonStyle style;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  /// Cor própria do ícone, como o X vermelho do "Remover".
  final Color? leadingIconColor;
  final double iconSize;
  final bool isLink;

  /// Ocupa toda a largura disponível (w-full).
  final bool isExpanded;
  final bool isEnabled;
  final bool? isToggled;
  final double horizontalPadding;
  final TextStyle? textStyle;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Widgets extras antes ou depois do texto, como o contador do carrinho.
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      isLink: isLink,
      isEnabled: isEnabled,
      isToggled: isToggled,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: style.borderRadius,
      builder: (context, state) {
        final isHighlighted = state.isHovered;
        final foreground = isHighlighted ? (style.hoverForeground ?? style.foreground) : style.foreground;
        final background = isHighlighted ? (style.hoverBackground ?? style.background) : style.background;
        final shadow = isHighlighted ? (style.hoverShadow ?? style.shadow) : style.shadow;
        final isUnderlined = style.alwaysUnderlined || (style.underlineOnHover && isHighlighted);
        final baseTextStyle = textStyle ?? AppTextStyles.medium.emphasized;

        final children = <Widget>[
          ?leading,
          if (leadingIcon != null) Icon(leadingIcon, size: iconSize, color: leadingIconColor ?? foreground),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: baseTextStyle.copyWith(
                color: foreground,
                decoration: isUnderlined ? TextDecoration.underline : TextDecoration.none,
                decorationColor: foreground,
              ),
            ),
          ),
          if (trailingIcon != null) Icon(trailingIcon, size: iconSize, color: foreground),
          ?trailing,
        ];

        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: BoxDecoration(
            color: background ?? Colors.transparent,
            borderRadius: style.borderRadius,
            border: style.borderColor == null ? null : Border.all(color: style.borderColor!, width: style.borderWidth),
            boxShadow: shadow,
          ),
          child: Row(
            mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: children,
          ),
        );
      },
    );
  }
}

/// Botão só com ícone. Sempre tem um nome para o leitor de tela, como "Fechar".
class CanIconButton extends StatelessWidget {
  const CanIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.size = AppSizes.minTarget,
    this.iconSize = 24,
    this.isRound = true,
    this.hasBorder = true,
    this.color = AppColors.title,
    this.hoverColor,
    this.hoverBackground = AppColors.card,
    this.isEnabled = true,
    this.disabledColor = AppColors.disabled,
    this.tooltip,
    this.focusNode,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final bool isRound;
  final bool hasBorder;
  final Color color;
  final Color? hoverColor;
  final Color? hoverBackground;
  final bool isEnabled;
  final Color disabledColor;
  final String? tooltip;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final borderRadius = isRound ? AppRadii.fullAll : AppRadii.mediumAll;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      isEnabled: isEnabled,
      borderRadius: borderRadius,
      tooltip: tooltip,
      focusNode: focusNode,
      builder: (context, state) {
        final isHighlighted = state.isHovered && isEnabled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isHighlighted ? hoverBackground : Colors.transparent,
            borderRadius: borderRadius,
            border: hasBorder ? Border.all(color: AppColors.borderInput) : null,
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: !isEnabled ? disabledColor : (isHighlighted ? (hoverColor ?? color) : color),
          ),
        );
      },
    );
  }
}

/// Link de texto, sublinhado sempre ou só no hover, como os do rodapé e da trilha.
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.style,
    this.color = AppColors.primaryFocus,
    this.hoverColor = AppColors.title,
    this.isAlwaysUnderlined = true,
    this.minHeight = 24,
    this.semanticLabel,
    this.isLink = true,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final TextStyle? style;
  final Color color;
  final Color hoverColor;
  final bool isAlwaysUnderlined;

  /// Permite levar o foco ao link, como depois de remover o jogo de cima.
  final FocusNode? focusNode;

  /// Altura mínima de 24 px para o alvo de clique (WCAG 2.5.8).
  final double minHeight;
  final String? semanticLabel;
  final bool isLink;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      isLink: isLink,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      borderRadius: AppRadii.smallAll,
      builder: (context, state) {
        final isUnderlined = isAlwaysUnderlined || state.isHovered;
        final textColor = state.isHovered ? hoverColor : color;
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: (style ?? AppTextStyles.medium).copyWith(
                color: textColor,
                decoration: isUnderlined ? TextDecoration.underline : TextDecoration.none,
                decorationColor: textColor,
              ),
            ),
          ),
        );
      },
    );
  }
}
