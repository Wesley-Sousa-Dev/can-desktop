import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../navigation/shell_services.dart';
import '../../platform/desktop_window.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../ui/pressable.dart';

const double _titleBarHeight = 32;
const double _captionButtonWidth = 46;

/// Barra de título da janela, desenhada pela Can no lugar da nativa: voltar e
/// avançar, o título da tela e os botões de minimizar, maximizar e fechar.
/// Arrastar a área vazia move a janela; clicar duas vezes maximiza.
class WindowTitleBar extends StatelessWidget {
  const WindowTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    final window = context.read<DesktopWindow>();
    final history = ShellServices.of(context).navigationHistory;
    final titleController = ShellServices.of(context).windowTitleController;

    return SizedBox(
      height: _titleBarHeight,
      child: Stack(
        children: [
          // Fica por baixo de tudo: só o espaço vazio arrasta a janela, e os
          // botões por cima continuam recebendo o clique na hora.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => window.startDragging(),
              onDoubleTap: window.toggleMaximize,
              child: const ColoredBox(color: AppColors.backgroundBase),
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 4),
              ListenableBuilder(
                listenable: history,
                builder: (context, _) => Row(
                  children: [
                    _TitleBarButton(
                      icon: LucideIcons.arrowLeft,
                      semanticLabel: 'Voltar',
                      tooltip: 'Voltar (Alt + ←)',
                      onPressed: history.canGoBack ? history.goBack : null,
                    ),
                    _TitleBarButton(
                      icon: LucideIcons.arrowRight,
                      semanticLabel: 'Avançar',
                      tooltip: 'Avançar (Alt + →)',
                      onPressed: history.canGoForward ? history.goForward : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IgnorePointer(
                child: Row(
                  spacing: 8,
                  children: [
                    Image.asset('assets/brand/can-emblem.png', width: 16, height: 16, excludeFromSemantics: true),
                    ValueListenableBuilder<String>(
                      valueListenable: titleController,
                      builder: (context, pageTitle, _) => Text(
                        '$pageTitle | ${AppConfig.appName}',
                        style: AppTextStyles.small.withColor(AppColors.subtitle),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _CaptionButton(icon: LucideIcons.minus, semanticLabel: 'Minimizar', onPressed: window.minimize),
              ValueListenableBuilder<bool>(
                valueListenable: window.isMaximized,
                builder: (context, isMaximized, _) => _CaptionButton(
                  icon: isMaximized ? LucideIcons.copy : LucideIcons.square,
                  semanticLabel: isMaximized ? 'Restaurar' : 'Maximizar',
                  onPressed: window.toggleMaximize,
                ),
              ),
              _CaptionButton(icon: LucideIcons.x, semanticLabel: 'Fechar', isClose: true, onPressed: window.close),
            ],
          ),
        ],
      ),
    );
  }
}

class _TitleBarButton extends StatelessWidget {
  const _TitleBarButton({required this.icon, required this.semanticLabel, required this.tooltip, this.onPressed});

  final IconData icon;
  final String semanticLabel;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      tooltip: isEnabled ? tooltip : null,
      // O teclado tem Alt + ← e Alt + →; estes botões são para o mouse.
      isFocusable: false,
      builder: (context, state) => Container(
        width: 32,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: state.isHovered ? AppColors.card : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: isEnabled ? AppColors.title : AppColors.disabled),
      ),
    );
  }
}

/// Botões de minimizar, maximizar e fechar, no tamanho dos do Windows 11.
class _CaptionButton extends StatelessWidget {
  const _CaptionButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.isClose = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool isClose;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      isFocusable: false,
      showFocusRing: false,
      builder: (context, state) {
        // Fechar fica vermelho no hover, com o ícone escuro: texto claro sobre o
        // vermelho do manual ficaria abaixo do contraste mínimo.
        final background = state.isHovered ? (isClose ? AppColors.destructive : AppColors.card) : null;
        final iconColor = state.isHovered && isClose ? AppColors.onAccent : AppColors.title;
        return Container(
          width: _captionButtonWidth,
          height: _titleBarHeight,
          color: background,
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: iconColor),
        );
      },
    );
  }
}
