import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/date_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/genre.dart';
import '../../../domain/rules/catalog_rules.dart';
import '../../../domain/rules/pricing.dart';
import '../../../domain/rules/release_and_reviews.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../forms/form_fields.dart';
import '../game/game_cover.dart';
import '../game/price_tag.dart';
import '../game/review_summary_text.dart';
import '../ui/badges.dart';
import '../ui/buttons.dart';
import '../ui/pressable.dart';

final List<SelectOption<PriceLimit>> priceLimitOptions = [
  for (final priceLimit in PriceLimit.values) SelectOption(priceLimit, priceLimit.label),
];

/// Painel lateral de filtros, como o da Steam. Em janelas estreitas ele vira
/// um botão "Filtros" que abre o painel, para a lista aparecer logo.
class CatalogFiltersPanel extends StatefulWidget {
  const CatalogFiltersPanel({
    super.key,
    required this.filters,
    required this.genreCounts,
    required this.genreLegend,
    required this.onFiltersChange,
  });

  final CatalogFilters filters;
  final List<GenreCount> genreCounts;

  /// Título do grupo de gêneros: "Gêneros" na busca, "Combinar com" na página de um gênero.
  final String genreLegend;
  final ValueChanged<CatalogFilters> onFiltersChange;

  @override
  State<CatalogFiltersPanel> createState() => _CatalogFiltersPanelState();
}

class _CatalogFiltersPanelState extends State<CatalogFiltersPanel> {
  final FocusNode _priceLimitFocusNode = FocusNode(debugLabel: 'price-limit');
  bool _isOpenInNarrowWindow = false;

  @override
  void dispose() {
    _priceLimitFocusNode.dispose();
    super.dispose();
  }

  void _toggleGenre(Genre genre, bool isChecked) {
    final genreIds = isChecked
        ? [...widget.filters.genreIds, genre.id]
        : widget.filters.genreIds.where((genreId) => genreId != genre.id).toList();
    widget.onFiltersChange(widget.filters.copyWith(genreIds: genreIds));
  }

  // O botão some quando não há filtro ligado. O foco vai antes para o
  // primeiro filtro, para não se perder com o botão.
  void _clearFilters() {
    _priceLimitFocusNode.requestFocus();
    widget.onFiltersChange(CatalogFilters(searchTerm: widget.filters.searchTerm));
  }

  @override
  Widget build(BuildContext context) {
    final activeFilterCount = countActiveCatalogFilters(widget.filters);
    final isLargeWindow = context.isLargeWindow;
    final panel = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Semantics(header: true, child: Text('FILTROS', style: AppTextStyles.xLarge.trackingWide)),
          SelectField<PriceLimit>(
            label: 'Preço máximo',
            value: widget.filters.priceLimit,
            options: priceLimitOptions,
            focusNode: _priceLimitFocusNode,
            onChanged: (priceLimit) => widget.onFiltersChange(widget.filters.copyWith(priceLimit: priceLimit)),
          ),
          CheckboxField(
            label: 'Só jogos em promoção',
            value: widget.filters.onlyDiscounted,
            onChanged: (isChecked) => widget.onFiltersChange(widget.filters.copyWith(onlyDiscounted: isChecked)),
          ),
          if (widget.genreCounts.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.genreLegend.toUpperCase(),
                  style: AppTextStyles.small.trackingWide.withColor(AppColors.subtitle),
                ),
                for (final genreCount in widget.genreCounts)
                  CheckboxField(
                    label: genreCount.genre.name,
                    value: widget.filters.genreIds.contains(genreCount.genre.id),
                    onChanged: (isChecked) => _toggleGenre(genreCount.genre, isChecked),
                    trailing: Semantics(
                      label: '${genreCount.count} ${genreCount.count == 1 ? 'jogo' : 'jogos'}',
                      excludeSemantics: true,
                      child: Text('${genreCount.count}', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                    ),
                  ),
              ],
            ),
          if (activeFilterCount > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: CanButton(
                label: 'Limpar filtros',
                style: CanButtonStyle.textLink,
                horizontalPadding: 8,
                onPressed: _clearFilters,
              ),
            ),
        ],
      ),
    );

    if (isLargeWindow) {
      return panel;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        FiltersToggleButton(
          activeFilterCount: activeFilterCount,
          isOpen: _isOpenInNarrowWindow,
          onPressed: () => setState(() => _isOpenInNarrowWindow = !_isOpenInNarrowWindow),
        ),
        if (_isOpenInNarrowWindow) panel,
      ],
    );
  }
}

/// Botão "Filtros" com a quantidade de filtros ligados e a seta de abrir e fechar.
class FiltersToggleButton extends StatelessWidget {
  const FiltersToggleButton({
    super.key,
    required this.activeFilterCount,
    required this.isOpen,
    required this.onPressed,
  });

  final int activeFilterCount;
  final bool isOpen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CanButton(
      label: 'Filtros',
      horizontalPadding: 16,
      isToggled: isOpen,
      semanticLabel: activeFilterCount > 0
          ? 'Filtros, $activeFilterCount ${activeFilterCount == 1 ? 'ativo' : 'ativos'}'
          : 'Filtros',
      style: const CanButtonStyle(
        background: AppColors.card,
        hoverBackground: AppColors.panel,
        foreground: AppColors.title,
        borderColor: AppColors.borderInput,
      ),
      leadingIcon: LucideIcons.slidersHorizontal,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (activeFilterCount > 0) CountBadge(count: activeFilterCount),
          AnimatedRotation(
            turns: isOpen ? 0.5 : 0,
            duration: const Duration(milliseconds: 150),
            child: const Icon(LucideIcons.chevronDown, size: 20, color: AppColors.title),
          ),
        ],
      ),
      onPressed: onPressed,
    );
  }
}

/// Linha detalhada da lista de um gênero, como a da Steam: capa, descrição,
/// ficha, capturas de tela e uma faixa com o preço.
class GameShowcaseRow extends StatelessWidget {
  const GameShowcaseRow({super.key, required this.game});

  static const int _thumbnailsShown = 3;

  // A API junta gêneros e categorias da Steam, e um jogo pode ter mais de 10;
  // como na lista da Steam, só as primeiras aparecem.
  static const int _tagsShown = 6;

  final GameShowcase game;

  @override
  Widget build(BuildContext context) {
    void openGame() => context.go(AppRoutes.game(game.id));
    final thumbnailUrls = game.screenshotUrls.take(_thumbnailsShown).toList();
    final termStyle = AppTextStyles.small.withColor(AppColors.subtitle);

    TableRow detailRow(String term, Widget value) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 12, bottom: 4),
          child: Text(term.toUpperCase(), style: termStyle),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 4), child: value),
      ],
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                SizedBox(
                  width: 208,
                  child: Column(
                    spacing: 8,
                    children: [
                      // A capa repete o link do título, então fica fora do teclado e do leitor de tela.
                      ExcludeSemantics(
                        child: Pressable(
                          isLink: true,
                          isFocusable: false,
                          onPressed: openGame,
                          builder: (context, state) => ClipRRect(
                            borderRadius: AppRadii.mediumAll,
                            child: GameCover(imageUrl: game.coverImageUrl, isZoomed: state.isHovered),
                          ),
                        ),
                      ),
                      // Capturas de tela decorativas: a página do jogo tem a galeria completa.
                      if (thumbnailUrls.isNotEmpty)
                        ExcludeSemantics(
                          child: Row(
                            spacing: 8,
                            children: [
                              for (final thumbnailUrl in thumbnailUrls)
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: AppRadii.smallAll,
                                    child: AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: NetworkScreenshot(imageUrl: thumbnailUrl, decodeWidth: 160),
                                    ),
                                  ),
                                ),
                              for (var index = thumbnailUrls.length; index < _thumbnailsShown; index++)
                                const Expanded(child: SizedBox.shrink()),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      TextLink(
                        label: game.title,
                        style: AppTextStyles.xLarge,
                        color: AppColors.title,
                        hoverColor: AppColors.primaryFocus,
                        isAlwaysUnderlined: false,
                        onPressed: openGame,
                      ),
                      Text(game.shortDescription, style: AppTextStyles.medium),
                      Table(
                        columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
                        defaultVerticalAlignment: TableCellVerticalAlignment.top,
                        children: [
                          detailRow(
                            'Categorias',
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: [for (final tag in game.tags.take(_tagsShown)) TagChip(tag)],
                            ),
                          ),
                          detailRow(
                            isGameReleased(game) ? 'Lançamento' : 'Lançamento previsto',
                            Text(
                              game.releaseDate == null ? 'Não informado' : formatShortDate(game.releaseDate!),
                              style: AppTextStyles.small,
                            ),
                          ),
                          detailRow(
                            'Desenvolvido por',
                            Text(game.developer.isEmpty ? 'Não informado' : game.developer, style: AppTextStyles.small),
                          ),
                          detailRow(
                            'Distribuído por',
                            Text(game.publisher.isEmpty ? 'Não informado' : game.publisher, style: AppTextStyles.small),
                          ),
                        ],
                      ),
                      if (game.reviewSummary != null)
                        ReviewSummaryText(reviewSummary: game.reviewSummary!)
                      else
                        Text(describeMissingReviews(game), style: AppTextStyles.small.withColor(AppColors.subtitle)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            color: AppColors.backgroundBase,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            alignment: Alignment.centerRight,
            child: PriceTag(game: game),
          ),
        ],
      ),
    );
  }
}
