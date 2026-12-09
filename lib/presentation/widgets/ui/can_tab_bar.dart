import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import 'pressable.dart';

enum CanTabStyle {
  /// Pílulas, como as abas do catálogo da loja.
  pill,

  /// Texto em maiúsculas com traço embaixo, como os recortes da página de gênero.
  underline,
}

class CanTab<T> {
  const CanTab(this.id, this.label);

  final T id;
  final String label;
}

/// Abas no padrão do W3C (APG): só a aba ativa entra na ordem do Tab, e as
/// setas, Home e End trocam de aba e levam o foco junto.
class CanTabBar<T> extends StatefulWidget {
  const CanTabBar({
    super.key,
    required this.tabs,
    required this.selectedId,
    required this.onSelected,
    required this.semanticLabel,
    this.style = CanTabStyle.pill,
  });

  final List<CanTab<T>> tabs;
  final T selectedId;
  final ValueChanged<T> onSelected;
  final String semanticLabel;
  final CanTabStyle style;

  @override
  State<CanTabBar<T>> createState() => _CanTabBarState<T>();
}

class _CanTabBarState<T> extends State<CanTabBar<T>> {
  late List<FocusNode> _focusNodes = _createFocusNodes();

  List<FocusNode> _createFocusNodes() => [for (final tab in widget.tabs) FocusNode(debugLabel: 'tab ${tab.label}')];

  @override
  void didUpdateWidget(CanTabBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.length != widget.tabs.length) {
      for (final focusNode in _focusNodes) {
        focusNode.dispose();
      }
      _focusNodes = _createFocusNodes();
    }
  }

  @override
  void dispose() {
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  int get _selectedIndex => widget.tabs.indexWhere((tab) => tab.id == widget.selectedId);

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final lastIndex = widget.tabs.length - 1;
    final currentIndex = _selectedIndex;
    final targetIndex = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => currentIndex == lastIndex ? 0 : currentIndex + 1,
      LogicalKeyboardKey.arrowLeft => currentIndex == 0 ? lastIndex : currentIndex - 1,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => lastIndex,
      _ => null,
    };
    if (targetIndex == null) {
      return KeyEventResult.ignored;
    }
    widget.onSelected(widget.tabs[targetIndex].id);
    _focusNodes[targetIndex].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex;
    for (final (index, focusNode) in _focusNodes.indexed) {
      focusNode.skipTraversal = index != selectedIndex;
    }
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleKey,
        child: Wrap(
          spacing: widget.style == CanTabStyle.pill ? 8 : 0,
          runSpacing: 8,
          children: [
            for (final (index, tab) in widget.tabs.indexed)
              _TabButton(
                label: tab.label,
                isSelected: index == selectedIndex,
                style: widget.style,
                focusNode: _focusNodes[index],
                onPressed: () => widget.onSelected(tab.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.style,
    required this.focusNode,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final CanTabStyle style;
  final FocusNode focusNode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isPill = style == CanTabStyle.pill;
    return Pressable(
      onPressed: onPressed,
      isSelected: isSelected,
      focusNode: focusNode,
      borderRadius: isPill ? AppRadii.fullAll : AppRadii.smallAll,
      builder: (context, state) {
        final isHighlighted = state.isHovered;
        if (isPill) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: AppRadii.fullAll,
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : (isHighlighted ? AppColors.primaryFocus : AppColors.borderInput),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTextStyles.medium.emphasized.withColor(
                  isSelected || isHighlighted ? AppColors.title : AppColors.subtitle,
                ),
              ),
            ),
          );
        }
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: isSelected ? AppColors.primaryFocus : Colors.transparent, width: 2),
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label.toUpperCase(),
              style: AppTextStyles.small.emphasized.trackingWide.withColor(
                isSelected || isHighlighted ? AppColors.title : AppColors.subtitle,
              ),
            ),
          ),
        );
      },
    );
  }
}
