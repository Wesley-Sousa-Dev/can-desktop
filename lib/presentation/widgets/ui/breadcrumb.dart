import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'buttons.dart';

class BreadcrumbItem {
  const BreadcrumbItem(this.label, [this.path]);

  final String label;

  /// O último item é a tela atual e não precisa de link.
  final String? path;
}

/// Trilha de navegação: "Loja › Ação › Nome do jogo".
class Breadcrumb extends StatelessWidget {
  const Breadcrumb({super.key, required this.items});

  final List<BreadcrumbItem> items;

  @override
  Widget build(BuildContext context) {
    final linkStyle = AppTextStyles.small;
    return Semantics(
      label: 'Trilha de navegação',
      container: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0) const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.subtitle),
            if (index == items.length - 1 || item.path == null)
              Text(item.label, style: linkStyle.withColor(AppColors.title))
            else
              TextLink(
                label: item.label,
                style: linkStyle,
                color: AppColors.subtitle,
                isAlwaysUnderlined: false,
                onPressed: () => context.go(item.path!),
              ),
          ],
        ],
      ),
    );
  }
}
