import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/game.dart';
import '../../../domain/usecases/catalog_usecases.dart';
import '../../navigation/app_routes.dart';
import '../../state/catalog/page_data_cubit.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/store/store_toolbar.dart';
import '../../widgets/ui/breadcrumb.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import 'game_details_sections.dart';
import 'media_gallery.dart';
import 'purchase_box.dart';

/// Página de um jogo: capturas de tela, preço, compra, descrição, requisitos,
/// idiomas, recursos, classificação e jogos parecidos.
class GamePage extends StatelessWidget {
  const GamePage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PageDataCubit<GamePageData>>();
    return switch (cubit.state) {
      PageDataFailure() => LoadErrorView(onRetry: cubit.load),
      PageDataNotFound() => const NotFoundView(),
      PageDataLoaded(data: final pageData) => _GameContent(pageData: pageData),
      PageDataLoading() => const PageScaffold(
        title: 'Carregando jogo',
        children: [StoreToolbar(), LoadingText('Carregando jogo...')],
      ),
    };
  }
}

List<BreadcrumbItem> _buildBreadcrumbItems(GameDetails game) {
  final primaryGenre = game.genres.firstOrNull;
  return [
    const BreadcrumbItem('Loja', AppRoutes.store),
    if (primaryGenre != null) BreadcrumbItem(primaryGenre.name, AppRoutes.genre(primaryGenre.id)),
    BreadcrumbItem(game.title),
  ];
}

class _GameContent extends StatelessWidget {
  const _GameContent({required this.pageData});

  final GamePageData pageData;

  @override
  Widget build(BuildContext context) {
    final game = pageData.game;
    final isLargeWindow = context.isLargeWindow;
    final hasRequirements =
        hasAnyRequirement(game.minimumRequirements) || hasAnyRequirement(game.recommendedRequirements);

    final gallery = MediaGallery(gameTitle: game.title, screenshotUrls: game.screenshotUrls);
    final summary = GameSummary(game: game);

    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 40,
      children: [
        PurchaseBox(game: game, purchaseOption: pageData.purchaseOption),
        if (game.aboutSections.isNotEmpty) AboutSection(sections: game.aboutSections),
        if (hasRequirements)
          SystemRequirementsSection(
            minimumRequirements: game.minimumRequirements,
            recommendedRequirements: game.recommendedRequirements,
          ),
      ],
    );

    final aside = Semantics(
      container: true,
      label: 'Mais informações sobre ${game.title}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (game.features.isNotEmpty) GameFeaturesPanel(features: game.features),
          AccessibilityPanel(accessibilityFeatures: game.accessibilityFeatures),
          if (game.languages.isNotEmpty) LanguagesPanel(languages: game.languages),
          if (game.ageRating != null)
            AgeRatingPanel(ageRating: game.ageRating!, descriptors: game.ageRatingDescriptors),
        ],
      ),
    );

    return PageScaffold(
      title: game.title,
      children: [
        const StoreToolbar(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Breadcrumb(items: _buildBreadcrumbItems(game)),
            PageTitle(game.title, isUpperCase: false, style: AppTextStyles.xxxLarge),
          ],
        ),
        if (isLargeWindow)
          SplitColumns(leading: gallery, trailing: summary)
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [gallery, summary]),
        if (isLargeWindow)
          SplitColumns(gap: 32, leading: mainColumn, trailing: aside)
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 32, children: [mainColumn, aside]),
        if (pageData.similarGames.isNotEmpty) SimilarGamesSection(games: pageData.similarGames),
      ],
    );
  }
}
