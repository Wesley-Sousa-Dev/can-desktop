import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../domain/entities/game.dart';
import '../../../domain/entities/genre.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/game/game_capsule.dart';
import '../../widgets/game/game_card.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/game/price_tag.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/can_tab_bar.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/pressable.dart';

/// Carrossel no padrão do W3C. Ele não avança sozinho: rotação automática
/// atrapalha quem lê devagar e exigiria um botão de pausa (WCAG 2.2.2).
class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel({super.key, required this.games});

  final List<GameShowcase> games;

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  int _activeSlideIndex = 0;

  void _showPreviousSlide() {
    final totalSlides = widget.games.length;
    setState(() => _activeSlideIndex = (_activeSlideIndex - 1 + totalSlides) % totalSlides);
  }

  void _showNextSlide() {
    setState(() => _activeSlideIndex = (_activeSlideIndex + 1) % widget.games.length);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.games.isEmpty) {
      return const SizedBox.shrink();
    }
    final activeGame = widget.games[_activeSlideIndex];
    final animationsEnabled = !MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Recomendados'),
        // A região viva faz o leitor de tela anunciar a nova recomendação a cada troca.
        Semantics(
          liveRegion: true,
          label: 'Recomendação ${_activeSlideIndex + 1} de ${widget.games.length}',
          child: AnimatedSwitcher(
            duration: animationsEnabled ? const Duration(milliseconds: 300) : Duration.zero,
            switchInCurve: Curves.easeOut,
            layoutBuilder: (currentChild, previousChildren) =>
                Stack(alignment: Alignment.topCenter, children: [...previousChildren, ?currentChild]),
            child: _FeaturedSlide(key: ValueKey(activeGame.id), game: activeGame),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            CanIconButton(
              icon: LucideIcons.chevronLeft,
              semanticLabel: 'Recomendação anterior',
              onPressed: _showPreviousSlide,
            ),
            Semantics(
              container: true,
              label: 'Escolher recomendação',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (slideIndex, game) in widget.games.indexed)
                    Pressable(
                      onPressed: () => setState(() => _activeSlideIndex = slideIndex),
                      semanticLabel: 'Recomendação ${slideIndex + 1}: ${game.title}',
                      isSelected: slideIndex == _activeSlideIndex,
                      borderRadius: AppRadii.fullAll,
                      // Área de clique de 44 px de altura; o indicador visual é menor.
                      builder: (context, state) => SizedBox(
                        width: 32,
                        height: AppSizes.minTarget,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: slideIndex == _activeSlideIndex ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: slideIndex == _activeSlideIndex ? AppColors.primaryFocus : AppColors.borderInput,
                              borderRadius: AppRadii.fullAll,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            CanIconButton(
              icon: LucideIcons.chevronRight,
              semanticLabel: 'Próxima recomendação',
              onPressed: _showNextSlide,
            ),
          ],
        ),
      ],
    );
  }
}

class _FeaturedSlide extends StatelessWidget {
  const _FeaturedSlide({super.key, required this.game});

  final GameShowcase game;

  @override
  Widget build(BuildContext context) {
    final isLargeWindow = context.isLargeWindow;
    // O nome do link vem do próprio conteúdo (título, descrição, gêneros e
    // preço): um rótulo com o título faria o Narrador lê-lo duas vezes.
    return Pressable(
      isLink: true,
      borderRadius: AppRadii.largeAll,
      onPressed: () => context.go(AppRoutes.game(game.id)),
      builder: (context, state) {
        // A capa da Steam é pequena para esta área: a primeira captura de tela tem resolução para ela.
        final image = GameCover(
          imageUrl: game.screenshotUrls.isEmpty ? game.coverImageUrl : game.screenshotUrls.first,
          shape: CoverShape.screenshot,
          decodeWidth: 1280,
        );
        final details = Padding(
          padding: EdgeInsets.all(isLargeWindow ? 24 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Text(
                    game.title,
                    style: (isLargeWindow ? AppTextStyles.xxLarge : AppTextStyles.xLarge).withColor(
                      state.isHovered ? AppColors.primaryFocus : AppColors.title,
                    ),
                  ),
                  Text(game.shortDescription, style: AppTextStyles.medium.withColor(AppColors.subtitle)),
                  if (game.genres.isNotEmpty)
                    TagList(tags: [for (final genre in game.genres) genre.name], semanticLabel: 'Gêneros'),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PriceTag(game: game),
                ),
              ),
            ],
          ),
        );

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.strong,
          ),
          child: isLargeWindow
              ? LayoutFocusOrder(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final imageWidth = constraints.maxWidth * 2 / 3;
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: imageWidth,
                              child: Column(children: [image]),
                            ),
                            Expanded(child: details),
                          ],
                        ),
                      );
                    },
                  ),
                )
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [image, details]),
        );
      },
    );
  }
}

/// Ofertas da loja em cápsulas que crescem ao passar o mouse, como na Steam.
class SpecialOffersSection extends StatelessWidget {
  const SpecialOffersSection({super.key, required this.games});

  final List<GameShowcase> games;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Ofertas especiais', description: 'Os maiores descontos da semana.'),
        if (games.isEmpty)
          Text('Nenhuma oferta no momento.', style: AppTextStyles.medium.withColor(AppColors.subtitle))
        else
          CanGrid(
            columns: context.isLargeWindow ? 4 : 2,
            children: [for (final game in games) GameCapsule(game: game, size: GameCapsuleSize.small)],
          ),
      ],
    );
  }
}

const Map<GenreId, IconData> _genreIcons = {
  GenreId.action: LucideIcons.swords,
  GenreId.adventure: LucideIcons.compass,
  GenreId.rpg: LucideIcons.wandSparkles,
  GenreId.strategy: LucideIcons.castle,
  GenreId.racing: LucideIcons.gauge,
  GenreId.simulation: LucideIcons.plane,
};

class GenreBrowseSection extends StatelessWidget {
  const GenreBrowseSection({super.key, required this.genres});

  final List<Genre> genres;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Navegue por gênero'),
        CanGrid(
          columns: 3,
          children: [
            for (final genre in genres)
              Pressable(
                isLink: true,
                borderRadius: AppRadii.largeAll,
                onPressed: () => context.go(AppRoutes.genre(genre.id)),
                builder: (context, state) => AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 112),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: AppRadii.largeAll,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [state.isHovered ? AppColors.primary : AppColors.primaryHover, AppColors.card],
                    ),
                    boxShadow: state.isHovered ? AppShadows.medium : AppShadows.soft,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 16,
                    children: [
                      Icon(_genreIcons[genre.id], size: 32, color: AppColors.title),
                      Text(genre.name, style: AppTextStyles.xLarge),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class CatalogTabData {
  const CatalogTabData({required this.id, required this.label, required this.games, required this.emptyMessage});

  final String id;
  final String label;
  final List<Game> games;
  final String emptyMessage;
}

class CatalogTabs extends StatefulWidget {
  const CatalogTabs({super.key, required this.tabs});

  final List<CatalogTabData> tabs;

  @override
  State<CatalogTabs> createState() => _CatalogTabsState();
}

class _CatalogTabsState extends State<CatalogTabs> {
  late String _selectedTabId = widget.tabs.first.id;

  @override
  Widget build(BuildContext context) {
    final selectedTab = widget.tabs.firstWhere((tab) => tab.id == _selectedTabId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Explore o catálogo'),
        CanTabBar<String>(
          semanticLabel: 'Explore o catálogo',
          tabs: [for (final tab in widget.tabs) CanTab(tab.id, tab.label)],
          selectedId: _selectedTabId,
          onSelected: (tabId) => setState(() => _selectedTabId = tabId),
        ),
        const SizedBox(height: 16),
        if (selectedTab.games.isEmpty)
          Text(selectedTab.emptyMessage, style: AppTextStyles.medium.withColor(AppColors.subtitle))
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [for (final game in selectedTab.games) GameListItem(game: game)],
          ),
      ],
    );
  }
}
