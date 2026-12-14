import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/shell/page_scaffold.dart';
import 'soda_rocket_art.dart';

/// Moldura das telas de entrar e criar conta: arte à esquerda e formulário à
/// direita. Em janelas estreitas, a arte vira uma faixa curta acima do formulário.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.taglineStart,
    required this.taglineHighlight,
    required this.child,
  });

  final String title;
  final String taglineStart;
  final String taglineHighlight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLargeWindow = context.isLargeWindow;
    final taglineStyle = (isLargeWindow ? AppTextStyles.xxxxLarge : AppTextStyles.xxLarge);

    final art = Stack(
      children: [
        Positioned.fill(child: SodaRocketArt(fit: isLargeWindow ? SodaRocketFit.contain : SodaRocketFit.cover)),
        // Escurece a base da arte para garantir o contraste do texto por cima dela.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: isLargeWindow ? 384 : 192,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [AppColors.backgroundBase, AppColors.backgroundBase.withValues(alpha: 0)],
                stops: [isLargeWindow ? 0.5 : 0.35, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: isLargeWindow ? 40 : 24,
          right: isLargeWindow ? 40 : 24,
          bottom: isLargeWindow ? 40 : 24,
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(taglineStart.toUpperCase(), style: taglineStyle),
                Text(taglineHighlight.toUpperCase(), style: taglineStyle.withColor(AppColors.primaryFocus)),
              ],
            ),
          ),
        ),
      ],
    );

    final form = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
      child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 448), child: child),
      ),
    );

    return PageScaffold(
      title: title,
      verticalPadding: 32,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.strong,
          ),
          // A arte acompanha a altura do formulário (no mínimo 640). Quem mede
          // é o formulário, na camada de baixo do Stack; a arte só preenche a
          // metade esquerda. Um IntrinsicHeight faria o mesmo, mas quebra com
          // formulários que usam LayoutBuilder, como a CanGrid do cadastro.
          child: isLargeWindow
              ? Stack(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(child: SizedBox(height: 640)),
                        Expanded(child: form),
                      ],
                    ),
                    Positioned.fill(
                      child: Row(
                        children: [
                          Expanded(
                            child: ColoredBox(color: AppColors.backgroundBase, child: art),
                          ),
                          const Expanded(child: SizedBox.shrink()),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 256,
                      child: ColoredBox(color: AppColors.backgroundBase, child: art),
                    ),
                    form,
                  ],
                ),
        ),
      ],
    );
  }
}
