import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/genre.dart';
import '../../../domain/rules/catalog_rules.dart';
import '../../../domain/usecases/catalog_usecases.dart';
import '../../navigation/app_routes.dart';
import '../../state/catalog/page_data_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/catalog/catalog_widgets.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/game/game_capsule.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/shell/site_header.dart';
import '../../widgets/store/store_toolbar.dart';
import '../../widgets/ui/breadcrumb.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/can_tab_bar.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/status_message.dart';

/// Página de um gênero: títulos populares e a lista completa, com recortes,
/// busca e filtros, como as páginas de categoria da Steam.
class GenrePage extends StatelessWidget {
  const GenrePage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PageDataCubit<GenreCatalog>>();
    return switch (cubit.state) {
      PageDataFailure() => LoadErrorView(onRetry: cubit.load),
      PageDataNotFound() => const NotFoundView(),
      PageDataLoaded(data: final catalog) => _GenreContent(catalog: catalog),
      PageDataLoading() => const PageScaffold(
        title: 'Gêneros',
        children: [StoreToolbar(), LoadingText('Carregando jogos...')],
      ),
    };
  }
}

class _GenreContent extends StatelessWidget {
  const _GenreContent({required this.catalog});

  final GenreCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final genre = catalog.genre;
    return PageScaffold(
      title: 'Jogos de ${genre.name}',
      children: [
        const StoreToolbar(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Breadcrumb(
              items: [
                const BreadcrumbItem('Loja', AppRoutes.store),
                BreadcrumbItem('Gêneros', AppRoutes.storeSection(StoreSection.genres)),
                BreadcrumbItem(genre.name),
              ],
            ),
            _GenreNavigation(genres: catalog.allGenres, currentGenreId: genre.id),
          ],
        ),
        _GenreHero(
          genre: genre,
          gameCount: catalog.games.length,
          backgroundImageUrl: catalog.popularTitles.firstOrNull?.screenshotUrls.firstOrNull,
        ),
        if (catalog.popularTitles.isNotEmpty) _PopularTitlesSection(games: catalog.popularTitles),
        _GenreCatalogSection(genre: genre, games: catalog.games),
      ],
    );
  }
}

/// Faixa com todos os gêneros, como a do topo das páginas de categoria da Steam.
class _GenreNavigation extends StatelessWidget {
  const _GenreNavigation({required this.genres, required this.currentGenreId});

  final List<Genre> genres;
  final GenreId currentGenreId;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Gêneros',
      child: Wrap(
        spacing: 4,
        children: [
          for (final genre in genres)
            NavigationItem(
              label: genre.name,
              isCurrentPage: genre.id == currentGenreId,
              textStyle: AppTextStyles.small,
              onPressed: () => context.go(AppRoutes.genre(genre.id)),
            ),
        ],
      ),
    );
  }
}

/// Topo da página de gênero, com o nome bem grande, como o "RPGS" da Steam.
class _GenreHero extends StatelessWidget {
  const _GenreHero({required this.genre, required this.gameCount, this.backgroundImageUrl});

  final Genre genre;
  final int gameCount;

  /// Captura de tela do jogo mais popular do gênero, usada de fundo.
  final String? backgroundImageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.strong,
      ),
      child: Stack(
        children: [
          if (backgroundImageUrl != null)
            Positioned.fill(
              child: Opacity(
                opacity: 0.3,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: NetworkScreenshot(imageUrl: backgroundImageUrl!, decodeWidth: 1280),
                ),
              ),
            ),
          // Escurece a imagem por inteiro para o texto ter contraste em qualquer ponto.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppColors.backgroundBase, AppColors.backgroundBase.withValues(alpha: 0.5)],
                ),
              ),
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 256),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Text('GÊNERO', style: AppTextStyles.small.emphasized.trackingWidest.withColor(AppColors.subtitle)),
                Semantics(
                  header: true,
                  child: Text(
                    toDisplayUpperCase(genre.name),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.xxxxLarge,
                  ),
                ),
                Text('${formatGameCount(gameCount)} na loja', style: AppTextStyles.medium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Títulos populares": os dois primeiros em destaque, como na Steam.
class _PopularTitlesSection extends StatelessWidget {
  const _PopularTitlesSection({required this.games});

  static const int _largeCapsuleCount = 2;

  final List<GameShowcase> games;

  @override
  Widget build(BuildContext context) {
    final isLargeWindow = context.isLargeWindow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Títulos populares'),
        CanGrid(
          columns: isLargeWindow ? 6 : 2,
          spans: isLargeWindow
              ? [for (var index = 0; index < games.length; index++) index < _largeCapsuleCount ? 3 : 2]
              : null,
          children: [
            for (final (index, game) in games.indexed)
              GameCapsule(
                game: game,
                size: index < _largeCapsuleCount ? GameCapsuleSize.large : GameCapsuleSize.medium,
              ),
          ],
        ),
      ],
    );
  }
}

String _describeMatchCount(int count) => count == 1 ? '1 correspondência' : '$count correspondências';

// Lista com todos os jogos do gênero, abaixo dos destaques, como a da Steam:
// abas de ordem (Tudo, Maiores descontos, Menor preço), busca e filtros ao lado.
class _GenreCatalogSection extends StatefulWidget {
  const _GenreCatalogSection({required this.genre, required this.games});

  final Genre genre;
  final List<GameShowcase> games;

  @override
  State<_GenreCatalogSection> createState() => _GenreCatalogSectionState();
}

class _GenreCatalogSectionState extends State<_GenreCatalogSection> {
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'genre-search');
  GenreView _selectedView = GenreView.all;
  CatalogFilters _filters = const CatalogFilters();

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _clearSearchAndFilters() {
    setState(() => _filters = const CatalogFilters());
    _searchFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final visibleGames = filterCatalog(applyGenreView(widget.games, _selectedView), _filters);
    final hasSearchOrFilters =
        normalizeForSearch(_filters.searchTerm).isNotEmpty || countActiveCatalogFilters(_filters) > 0;

    final filtersPanel = CatalogFiltersPanel(
      filters: _filters,
      genreCounts: countGamesByGenre(widget.games, ignoredGenreId: widget.genre.id),
      genreLegend: 'Combinar com',
      onFiltersChange: (filters) => setState(() => _filters = filters),
    );

    final results = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              CanTabBar<GenreView>(
                semanticLabel: 'Recortes dos jogos de ${widget.genre.name}',
                style: CanTabStyle.underline,
                tabs: [for (final view in GenreView.values) CanTab(view, view.label)],
                selectedId: _selectedView,
                onSelected: (view) => setState(() => _selectedView = view),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 288,
                  child: SearchField(
                    label: 'Buscar nesta lista',
                    value: _filters.searchTerm,
                    placeholder: 'Nome, categoria ou desenvolvedora',
                    focusNode: _searchFocusNode,
                    onChanged: (searchTerm) => setState(() => _filters = _filters.copyWith(searchTerm: searchTerm)),
                  ),
                ),
              ),
            ],
          ),
        ),
        // A contagem é anunciada sozinha quando a aba, a busca ou os filtros mudam.
        ResultCount(_describeMatchCount(visibleGames.length)),
        if (visibleGames.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [for (final game in visibleGames) GameShowcaseRow(game: game)],
          )
        else
          EmptyState(
            icon: LucideIcons.searchX,
            title: hasSearchOrFilters
                ? 'Nenhum jogo desta aba combina com a busca e os filtros.'
                : 'Nenhum jogo nesta aba por enquanto.',
            actions: [
              if (hasSearchOrFilters)
                CanButton(label: 'Limpar busca e filtros', horizontalPadding: 16, onPressed: _clearSearchAndFilters),
            ],
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Semantics(
          header: true,
          child: Text(
            toDisplayUpperCase('Todos os jogos de ${widget.genre.name}'),
            style: AppTextStyles.xLarge.trackingWide,
          ),
        ),
        if (context.isLargeWindow)
          SplitColumns(leadingWidth: 256, leading: filtersPanel, trailing: results)
        else
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [filtersPanel, results]),
      ],
    );
  }
}
