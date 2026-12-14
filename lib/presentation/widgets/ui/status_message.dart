import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Confirmação de uma ação ("foi adicionado ao carrinho"). É uma região viva:
/// o leitor de tela anuncia o texto sem tirar o foco do lugar (WCAG 4.1.3).
/// Fica sempre na tela, mesmo vazia, com altura reservada para a página não pular.
class StatusMessage extends StatelessWidget {
  const StatusMessage(this.message, {super.key, this.style, this.textAlign, this.reserveHeight = true});

  final String message;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool reserveHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: reserveHeight ? 24 : 0),
        child: Text(message, textAlign: textAlign, style: style ?? AppTextStyles.small),
      ),
    );
  }
}

/// Contagem que muda com a busca e os filtros ("12 RESULTADOS"), também anunciada sozinha.
class ResultCount extends StatelessWidget {
  const ResultCount(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(text.toUpperCase(), style: AppTextStyles.small.emphasized.trackingWide.withColor(AppColors.subtitle)),
    );
  }
}
