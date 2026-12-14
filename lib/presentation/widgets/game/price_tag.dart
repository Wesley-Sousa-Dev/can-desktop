import 'package:flutter/material.dart';

import '../../../core/formatting/currency_format.dart';
import '../../../domain/entities/game.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

/// Preço com desconto, "Gratuito" ou "Preço indisponível", na moeda do jogo.
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    final priceInCents = game.priceInCents;
    final currentPriceInCents = game.currentPriceInCents;

    if (priceInCents == null || currentPriceInCents == null) {
      return Text('Preço indisponível', style: AppTextStyles.small.withColor(AppColors.subtitle));
    }
    if (currentPriceInCents == 0) {
      return Text('Gratuito', style: AppTextStyles.medium.emphasized);
    }

    final formattedCurrentPrice = formatPriceInCents(currentPriceInCents, currencyCode: game.currencyCode);
    if (game.discountPercent == 0 || currentPriceInCents >= priceInCents) {
      return Text(formattedCurrentPrice, style: AppTextStyles.medium.emphasized);
    }

    final formattedFullPrice = formatPriceInCents(priceInCents, currencyCode: game.currencyCode);
    // O leitor de tela não anuncia o riscado, então ouve a frase completa.
    return Semantics(
      label: 'Desconto de ${game.discountPercent}%: de $formattedFullPrice por $formattedCurrentPrice.',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: const BoxDecoration(color: AppColors.cta, borderRadius: AppRadii.mediumAll),
            child: Text(
              '-${game.discountPercent}%',
              style: AppTextStyles.medium.emphasized.withColor(AppColors.onAccent),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formattedFullPrice,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.subtitle,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: AppColors.subtitle,
                ),
              ),
              Text(formattedCurrentPrice, style: AppTextStyles.medium.emphasized),
            ],
          ),
        ],
      ),
    );
  }
}
