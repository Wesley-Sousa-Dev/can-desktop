import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../navigation/app_routes.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../shell/page_scaffold.dart';
import 'buttons.dart';
import 'layout.dart';

/// Caminho da tela atual, para voltar a ela depois de entrar na conta.
String currentLocationOf(BuildContext context) => GoRouterState.of(context).uri.toString();

/// Telas de carrinho, lista de desejos e biblioteca antes de terem o que
/// mostrar: carregando, sem ninguém conectado ou sem resposta da API.
class CollectionPageState extends StatelessWidget {
  const CollectionPageState({
    super.key,
    required this.viewState,
    required this.title,
    required this.loadingText,
    required this.signInText,
    required this.onRetry,
  });

  final CollectionViewState viewState;

  /// Título da tela, o mesmo que ela mostra quando está pronta.
  final String title;
  final String loadingText;

  /// Por que entrar na conta, ex.: "Entre para ver os jogos do seu carrinho."
  final String signInText;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final currentLocation = currentLocationOf(context);
    return PageScaffold(
      title: title,
      gap: 24,
      children: [
        PageTitle(title),
        switch (viewState) {
          CollectionViewState.signedOut => EmptyState(
            icon: LucideIcons.logIn,
            title: 'Entre na sua conta',
            message: signInText,
            actions: [
              // Depois de entrar ou criar a conta, a pessoa volta para esta tela.
              CanButton(
                label: 'Entrar',
                isLink: true,
                horizontalPadding: 16,
                onPressed: () => context.go(AppRoutes.loginThenReturnTo(currentLocation)),
              ),
              CanButton(
                label: 'Criar conta',
                isLink: true,
                style: CanButtonStyle.secondary,
                horizontalPadding: 16,
                onPressed: () => context.go(AppRoutes.signupThenReturnTo(currentLocation)),
              ),
            ],
          ),
          CollectionViewState.error => EmptyState(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.errorText,
            title: 'Não foi possível carregar',
            message: 'O servidor da Can não respondeu. Confira sua conexão e tente de novo.',
            actions: [CanButton(label: 'Tentar de novo', horizontalPadding: 16, onPressed: onRetry)],
          ),
          _ => LoadingText(loadingText),
        },
      ],
    );
  }
}

/// "Carregando..." anunciado pelo leitor de tela.
class LoadingText extends StatelessWidget {
  const LoadingText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(liveRegion: true, child: Text(text, style: AppTextStyles.medium.withColor(AppColors.subtitle)));
  }
}

/// Aparece quando uma tela não consegue os jogos da API (servidor fora do ar
/// ou sem internet). Explica o que houve e oferece tentar de novo, em vez de
/// uma tela quebrada.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Não foi possível carregar',
      maxWidth: 672,
      verticalPadding: 64,
      gap: 16,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Icon(LucideIcons.cloudOff, size: 48, color: AppColors.errorText),
        ),
        PageTitle('Não foi possível carregar a loja', isUpperCase: false, style: AppTextStyles.xxLarge),
        Text(
          'O servidor da Can não respondeu agora. Confira sua conexão e tente de novo em instantes.',
          style: AppTextStyles.medium,
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            CanButton(label: 'Tentar de novo', onPressed: onRetry),
            CanButton(
              label: 'Voltar para a loja',
              isLink: true,
              style: CanButtonStyle.secondary,
              onPressed: () => context.go(AppRoutes.store),
            ),
          ],
        ),
      ],
    );
  }
}

/// Mostrada para qualquer endereço inexistente e quando um jogo não é
/// encontrado. Explica o que houve e oferece um caminho de volta.
class NotFoundView extends StatelessWidget {
  const NotFoundView({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Página não encontrada',
      maxWidth: 672,
      verticalPadding: 64,
      gap: 16,
      children: [
        ExcludeSemantics(child: Text('404', style: AppTextStyles.xxxxLarge.withColor(AppColors.subtitle))),
        PageTitle('Página não encontrada', isUpperCase: false, style: AppTextStyles.xxLarge),
        Text(
          'O endereço pode estar errado ou esta página ainda não existe. Confira o que foi '
          'digitado ou volte para a loja.',
          style: AppTextStyles.medium,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: CanButton(label: 'Voltar para a loja', isLink: true, onPressed: () => context.go(AppRoutes.store)),
        ),
      ],
    );
  }
}
