import 'package:flutter/material.dart';

import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/rules/release_and_reviews.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// "Muito positivas (13.261 análises)": o rótulo em destaque e a quantidade
/// mais apagada, como na Steam. [countSuffix] fica vazio onde o termo ao lado
/// já diz que são análises ("ANÁLISES: Muito positivas (13.261)").
TextSpan buildReviewSummarySpan(ReviewSummary reviewSummary, {String countSuffix = ' análises'}) {
  return TextSpan(
    children: [
      TextSpan(text: getReviewLabel(reviewSummary), style: AppTextStyles.small.emphasized.withColor(AppColors.title)),
      TextSpan(
        text: ' (${formatCount(reviewSummary.totalReviews)}$countSuffix)',
        style: AppTextStyles.small.withColor(AppColors.subtitle),
      ),
    ],
  );
}

class ReviewSummaryText extends StatelessWidget {
  const ReviewSummaryText({super.key, required this.reviewSummary, this.countSuffix = ' análises'});

  final ReviewSummary reviewSummary;
  final String countSuffix;

  @override
  Widget build(BuildContext context) => Text.rich(buildReviewSummarySpan(reviewSummary, countSuffix: countSuffix));
}

/// O que aparece no lugar das análises quando a loja não as traz: antes do
/// lançamento ainda não existem; depois, a loja só não informou.
String describeMissingReviews(Game game) {
  return isGameReleased(game) ? 'A loja não informou as análises.' : 'As análises aparecem depois do lançamento.';
}
