import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../ui/buttons.dart';
import '../ui/pressable.dart';

class ErrorSummaryItem {
  const ErrorSummaryItem({required this.message, required this.target});

  final String message;

  /// Campo (ou botão) que o item leva o foco ao ser escolhido.
  final FocusNode target;
}

/// Leva o foco ao campo e rola a tela até ele, para a pessoa já poder corrigir digitando.
void focusAndReveal(FocusNode target) {
  target.requestFocus();
  final targetContext = target.context;
  if (targetContext != null) {
    Scrollable.ensureVisible(targetContext, alignment: 0.5, duration: const Duration(milliseconds: 200));
  }
}

/// Resumo de erros no topo do formulário, no padrão do gov.uk: ao falhar o
/// envio, o foco vem para cá, o leitor de tela lê a lista inteira e cada
/// item leva direto ao campo com problema.
class FormErrorSummary extends StatelessWidget {
  const FormErrorSummary({super.key, required this.title, required this.items, required this.focusNode});

  final String title;
  final List<ErrorSummaryItem> items;

  /// O formulário move o foco para cá quando o envio falha.
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    return Focus(
      focusNode: focusNode,
      child: ListenableBuilder(
        listenable: focusNode,
        builder: (context, child) => FocusRing(
          isVisible: focusNode.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
          child: child!,
        ),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: AppRadii.mediumAll,
              border: Border.all(color: AppColors.destructive, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    const Icon(LucideIcons.circleAlert, size: 20, color: AppColors.errorText),
                    Expanded(
                      child: Semantics(header: true, child: Text(title, style: AppTextStyles.medium.emphasized)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 28, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      for (final item in items)
                        TextLink(
                          label: item.message,
                          isLink: false,
                          style: AppTextStyles.small,
                          color: AppColors.errorText,
                          onPressed: () => focusAndReveal(item.target),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão de envio com estado de carregamento. Durante o envio ele continua
/// focável (como o aria-disabled do site): um botão desabilitado perde o foco,
/// e o teclado voltaria ao início da tela.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.onPressed,
    this.style = CanButtonStyle.primary,
    this.focusNode,
  });

  final String label;
  final String loadingLabel;
  final bool isLoading;
  final VoidCallback onPressed;

  /// CanButtonStyle.cta (verde) é para a ação de compra; o resto usa a cor principal.
  final CanButtonStyle style;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return CanButton(
      label: isLoading ? loadingLabel : label,
      onPressed: onPressed,
      isEnabled: !isLoading,
      isExpanded: true,
      focusNode: focusNode,
      style: CanButtonStyle(
        background: style.background,
        hoverBackground: style.hoverBackground,
        foreground: style.foreground,
        hoverForeground: style.hoverForeground,
        borderColor: style.borderColor,
        underlineOnHover: style.underlineOnHover,
        shadow: style.shadow ?? AppShadows.soft,
        hoverShadow: style.hoverShadow,
      ),
      leading: isLoading ? SpinningIcon(color: style.foreground) : null,
    );
  }
}

/// Ícone de carregamento girando. Fica parado para quem pediu menos movimento ao sistema.
class SpinningIcon extends StatefulWidget {
  const SpinningIcon({super.key, required this.color, this.size = 20});

  final Color color;
  final double size;

  @override
  State<SpinningIcon> createState() => _SpinningIconState();
}

class _SpinningIconState extends State<SpinningIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Icon(LucideIcons.loaderCircle, size: widget.size, color: widget.color),
    );
  }
}
