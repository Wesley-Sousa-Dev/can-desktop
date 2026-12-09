import 'package:flutter/material.dart';

import '../../../core/formatting/text_format.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

/// Marcador (tag) com borda e texto ciano.
class TagChip extends StatelessWidget {
  const TagChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.tag),
        borderRadius: AppRadii.mediumAll,
      ),
      child: Text(label, style: AppTextStyles.small.withColor(AppColors.tag)),
    );
  }
}

/// Lista de marcadores que quebra linha quando não cabe.
class TagList extends StatelessWidget {
  const TagList({super.key, required this.tags, this.spacing = 8, this.semanticLabel});

  final List<String> tags;
  final double spacing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      container: semanticLabel != null,
      child: Wrap(spacing: spacing, runSpacing: spacing / 2, children: [for (final tag in tags) TagChip(tag)]),
    );
  }
}

/// Contador redondo roxo, como o do carrinho e o de filtros ativos.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(color: AppColors.primary, borderRadius: AppRadii.fullAll),
      child: Text('$count', style: AppTextStyles.small.emphasized),
    );
  }
}

enum AvatarSize { small, large }

/// Avatar com as iniciais, enquanto não existe envio de foto. É decorativo:
/// o nome da pessoa sempre aparece em texto ao lado.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.fullName, required this.size, this.ringColor});

  final String fullName;
  final AvatarSize size;

  /// Anel em volta, como o do perfil, que separa o avatar da faixa colorida.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final diameter = size == AvatarSize.small ? 32.0 : 96.0;
    final textStyle = size == AvatarSize.small ? AppTextStyles.small.emphasized : AppTextStyles.xxLarge;
    return ExcludeSemantics(
      child: Container(
        width: diameter + (ringColor == null ? 0 : 8),
        height: diameter + (ringColor == null ? 0 : 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: ringColor == null ? null : Border.all(color: ringColor!, width: 4),
        ),
        child: Text(getInitials(fullName), style: textStyle),
      ),
    );
  }
}

/// Selo "Novo" da biblioteca.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Novo na biblioteca',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(color: AppColors.tag, borderRadius: AppRadii.mediumAll),
        child: Text('Novo', style: AppTextStyles.small.emphasized.withColor(AppColors.onAccent)),
      ),
    );
  }
}
