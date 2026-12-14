import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';

/// Em que estado um elemento clicável está agora, para o visual reagir como
/// o hover e o :focus-visible do site.
class InteractionState {
  const InteractionState({required this.isHovered, required this.isFocusVisible});

  final bool isHovered;

  /// Foco vindo do teclado (equivale ao :focus-visible do CSS).
  final bool isFocusVisible;

  /// O CSS do site usa o mesmo visual para hover e foco em vários lugares.
  bool get isHighlighted => isHovered || isFocusVisible;
}

typedef InteractionBuilder = Widget Function(BuildContext context, InteractionState state);

/// Base de todo botão e link da Can: clique, Enter e Espaço, cursor de mão,
/// estados de hover e foco, contorno de foco único do site e a semântica
/// certa para o leitor de tela (botão ou link, marcado ou não).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.semanticLabel,
    this.isLink = false,
    this.isToggled,
    this.isSelected,
    this.isEnabled = true,
    this.isFocusable = true,
    this.focusNode,
    this.autofocus = false,
    this.borderRadius = AppRadii.mediumAll,
    this.showFocusRing = true,
    this.tooltip,
    this.onHoverChanged,
    this.onFocusChanged,
    this.excludeChildSemantics = false,
  });

  final VoidCallback? onPressed;
  final InteractionBuilder builder;

  /// Nome para o leitor de tela quando o texto visível não basta (botões só com ícone).
  final String? semanticLabel;

  /// Navega para outra tela (link) em vez de executar uma ação (botão).
  final bool isLink;

  /// Botão de alternância (aria-pressed).
  final bool? isToggled;

  /// Item escolhido em um grupo (aria-selected / aria-current).
  final bool? isSelected;

  /// Falso funciona como o aria-disabled do site: o elemento continua focável,
  /// para o teclado não se perder, mas o clique não faz nada.
  final bool isEnabled;

  /// Falso tira o elemento da ordem do Tab (tabIndex -1), como a capa que
  /// repete o link do título.
  final bool isFocusable;
  final FocusNode? focusNode;
  final bool autofocus;
  final BorderRadius borderRadius;
  final bool showFocusRing;
  final String? tooltip;
  final ValueChanged<bool>? onHoverChanged;
  final ValueChanged<bool>? onFocusChanged;
  final bool excludeChildSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _isHovered = false;
  bool _isFocusVisible = false;
  FocusNode? _internalFocusNode;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocusNode ??= FocusNode(debugLabel: 'Pressable'));

  @override
  void initState() {
    super.initState();
    _syncFocusability();
  }

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFocusability();
  }

  void _syncFocusability() {
    if (widget.focusNode == null) {
      _focusNode
        ..canRequestFocus = widget.isFocusable
        ..skipTraversal = !widget.isFocusable;
    }
  }

  @override
  void dispose() {
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _activate() {
    if (widget.isEnabled) {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInteractive = widget.onPressed != null;
    Widget content = widget.builder(
      context,
      InteractionState(isHovered: _isHovered && isInteractive, isFocusVisible: _isFocusVisible),
    );

    if (widget.showFocusRing) {
      content = FocusRing(isVisible: _isFocusVisible, borderRadius: widget.borderRadius, child: content);
    }

    content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isInteractive ? _activate : null,
      excludeFromSemantics: true,
      child: content,
    );

    content = FocusableActionDetector(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      enabled: isInteractive,
      mouseCursor: isInteractive && widget.isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate()),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => _activate()),
      },
      onShowHoverHighlight: (isHovered) {
        setState(() => _isHovered = isHovered);
        widget.onHoverChanged?.call(isHovered);
      },
      onShowFocusHighlight: (isFocusVisible) {
        setState(() => _isFocusVisible = isFocusVisible);
        widget.onFocusChanged?.call(isFocusVisible);
      },
      child: content,
    );

    content = Semantics(
      button: !widget.isLink,
      link: widget.isLink,
      label: widget.semanticLabel,
      toggled: widget.isToggled,
      selected: widget.isSelected,
      enabled: widget.isEnabled,
      excludeSemantics: widget.excludeChildSemantics,
      onTap: isInteractive ? _activate : null,
      child: content,
    );

    if (widget.tooltip != null) {
      content = Tooltip(message: widget.tooltip, excludeFromSemantics: true, child: content);
    }
    return content;
  }
}

/// Contorno de foco único do site: 2 px na cor de foco do manual, afastado
/// 2 px da borda do elemento. O contraste passa de 5:1 em todos os fundos.
class FocusRing extends StatelessWidget {
  const FocusRing({super.key, required this.isVisible, required this.child, this.borderRadius = AppRadii.mediumAll});

  final bool isVisible;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(foregroundPainter: isVisible ? _FocusRingPainter(borderRadius) : null, child: child);
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter(this.borderRadius);

  static const double _ringWidth = 2;
  static const double _ringOffset = 2;

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    const inflation = _ringOffset + _ringWidth / 2;
    final outline = borderRadius.resolve(TextDirection.ltr).toRRect(Offset.zero & size).inflate(inflation);
    canvas.drawRRect(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ringWidth
        ..color = AppColors.primaryFocus,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) => oldDelegate.borderRadius != borderRadius;
}
