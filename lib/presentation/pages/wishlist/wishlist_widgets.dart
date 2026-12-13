import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/date_format.dart';
import '../../../domain/rules/game_availability.dart';
import '../../../domain/rules/pricing.dart';
import '../../../domain/rules/release_and_reviews.dart';
import '../../../domain/rules/wishlist_rules.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/catalog/catalog_widgets.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/game/price_tag.dart';
import '../../widgets/game/review_summary_text.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/pressable.dart';

final List<SelectOption<WishlistSortOrder>> _sortOptions = [
  for (final sortOrder in WishlistSortOrder.values) SelectOption(sortOrder, sortOrder.label),
];

/// Barra da lista de desejos, como a da Steam: busca, filtros e ordenação.
/// Tudo é aplicado na hora, sem botão de enviar.
class WishlistToolbar extends StatefulWidget {
  const WishlistToolbar({
    super.key,
    required this.filters,
    required this.sortOrder,
    required this.searchFocusNode,
    required this.onFiltersChange,
    required this.onSortOrderChange,
  });

  final WishlistFilters filters;
  final WishlistSortOrder sortOrder;
  final FocusNode searchFocusNode;
  final ValueChanged<WishlistFilters> onFiltersChange;
  final ValueChanged<WishlistSortOrder> onSortOrderChange;

  @override
  State<WishlistToolbar> createState() => _WishlistToolbarState();
}

class _WishlistToolbarState extends State<WishlistToolbar> {
  final FocusNode _firstFilterFocusNode = FocusNode(debugLabel: 'wishlist-first-filter');
  bool _areFiltersOpen = false;

  @override
  void dispose() {
    _firstFilterFocusNode.dispose();
    super.dispose();
  }

  // O botão "Limpar filtros" some quando não há filtro ligado. O foco vai
  // antes para o primeiro filtro, para não se perder com o botão.
  void _clearPanelFilters() {
    _firstFilterFocusNode.requestFocus();
    widget.onFiltersChange(widget.filters.copyWith(onlyDiscounted: false, priceLimit: PriceLimit.any));
  }

  @override
  Widget build(BuildContext context) {
    final activeFilterCount = countActiveWishlistFilters(widget.filters);
    return Semantics(
      container: true,
      label: 'Buscar e filtrar a lista de desejos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              Expanded(
                child: SearchField(
                  label: 'Buscar na lista',
                  value: widget.filters.searchTerm,
                  placeholder: 'Nome, marcador ou gênero',
                  focusNode: widget.searchFocusNode,
                  onChanged: (searchTerm) => widget.onFiltersChange(widget.filters.copyWith(searchTerm: searchTerm)),
                ),
              ),
              FiltersToggleButton(
                activeFilterCount: activeFilterCount,
                isOpen: _areFiltersOpen,
                onPressed: () => setState(() => _areFiltersOpen = !_areFiltersOpen),
              ),
              SizedBox(
                width: 256,
                child: SelectField<WishlistSortOrder>(
                  label: 'Ordenar por',
                  value: widget.sortOrder,
                  options: _sortOptions,
                  onChanged: widget.onSortOrderChange,
                ),
              ),
            ],
          ),
          // Painel que abre embaixo da barra, sem cobrir a lista.
          if (_areFiltersOpen)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.panel,
                borderRadius: AppRadii.largeAll,
                boxShadow: AppShadows.soft,
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 32,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: 224,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mostrar só', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                        CheckboxField(
                          label: 'Jogos em promoção',
                          value: widget.filters.onlyDiscounted,
                          focusNode: _firstFilterFocusNode,
                          onChanged: (isChecked) =>
                              widget.onFiltersChange(widget.filters.copyWith(onlyDiscounted: isChecked)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 224,
                    child: SelectField<PriceLimit>(
                      label: 'Preço máximo',
                      value: widget.filters.priceLimit,
                      options: priceLimitOptions,
                      onChanged: (priceLimit) =>
                          widget.onFiltersChange(widget.filters.copyWith(priceLimit: priceLimit)),
                    ),
                  ),
                  if (activeFilterCount > 0)
                    CanButton(
                      label: 'Limpar filtros',
                      style: CanButtonStyle.textLink,
                      horizontalPadding: 8,
                      onPressed: _clearPanelFilters,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

enum MoveDirection { up, down }

class WishlistItemRow extends StatelessWidget {
  const WishlistItemRow({
    super.key,
    required this.item,
    required this.canReorder,
    required this.isFirst,
    required this.isLast,
    required this.isInCart,
    required this.isInLibrary,
    required this.isBeingDragged,
    required this.isDropTarget,
    required this.titleFocusNode,
    required this.onMove,
    required this.onRemove,
    required this.onAddToCart,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.onDragHover,
    required this.onDropped,
  });

  // A Steam manda de 10 a 15 marcadores por jogo; a linha mostra só os primeiros.
  static const int _tagsShown = 6;

  final WishlistItem item;

  /// Falso quando a lista está filtrada ou em outra ordem: aí as setas somem.
  final bool canReorder;
  final bool isFirst;
  final bool isLast;
  final bool isInCart;
  final bool isInLibrary;
  final bool isBeingDragged;
  final bool isDropTarget;
  final FocusNode titleFocusNode;
  final ValueChanged<MoveDirection> onMove;
  final VoidCallback onRemove;
  final VoidCallback onAddToCart;
  final VoidCallback onDragStarted;
  final VoidCallback onDragEnded;
  final ValueChanged<bool> onDragHover;
  final ValueChanged<String> onDropped;

  Widget _buildMainAction(BuildContext context) {
    final purchaseOption = getPurchaseOption(item.game);
    if (purchaseOption == PurchaseOption.unavailable) {
      return Text('Sem preço no momento', style: AppTextStyles.small.withColor(AppColors.subtitle));
    }
    // Jogo já comprado: não faz sentido comprar de novo.
    if (isInLibrary) {
      return CanButton(
        label: 'Na biblioteca',
        semanticLabel: 'Na biblioteca: ver biblioteca',
        isLink: true,
        style: CanButtonStyle.done,
        horizontalPadding: 16,
        leading: const Icon(LucideIcons.check, size: 20, color: AppColors.cta),
        onPressed: () => context.go(AppRoutes.library),
      );
    }
    // Gratuito ou pago, o jogo só entra na biblioteca por uma compra (POST /orders).
    if (isInCart) {
      return CanButton(
        label: 'No carrinho',
        semanticLabel: 'No carrinho: ver carrinho',
        isLink: true,
        style: CanButtonStyle.done,
        horizontalPadding: 16,
        leading: const Icon(LucideIcons.check, size: 20, color: AppColors.cta),
        onPressed: () => context.go(AppRoutes.cart),
      );
    }
    return CanButton(
      label: 'Carrinho',
      semanticLabel: 'Carrinho: adicionar ${item.game.title}',
      style: CanButtonStyle.cta,
      horizontalPadding: 16,
      leadingIcon: LucideIcons.plus,
      onPressed: onAddToCart,
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = item.game;
    void openGame() => context.go(AppRoutes.game(game.id));
    final purchaseOption = getPurchaseOption(game);

    final rowContent = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        // Coluna da posição, como a da Steam: setas, alça de arrastar e número.
        SizedBox(
          width: AppSizes.minTarget,
          child: Column(
            spacing: 4,
            children: [
              if (canReorder)
                _MoveButton(gameTitle: game.title, direction: MoveDirection.up, isUnavailable: isFirst, onMove: onMove),
              if (canReorder) _DragHandle(item: item, onDragStarted: onDragStarted, onDragEnded: onDragEnded),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Semantics(
                  label: 'Posição ${item.position}',
                  excludeSemantics: true,
                  child: Text('${item.position}', style: AppTextStyles.small.emphasized.withColor(AppColors.subtitle)),
                ),
              ),
              if (canReorder)
                _MoveButton(
                  gameTitle: game.title,
                  direction: MoveDirection.down,
                  isUnavailable: isLast,
                  onMove: onMove,
                ),
            ],
          ),
        ),
        // A capa repete o link do título. Fica fora do teclado e do leitor de tela.
        SizedBox(
          width: 192,
          child: ExcludeSemantics(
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
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextLink(
                        label: game.title,
                        style: AppTextStyles.xLarge,
                        color: AppColors.title,
                        hoverColor: AppColors.primaryFocus,
                        isAlwaysUnderlined: false,
                        focusNode: titleFocusNode,
                        onPressed: openGame,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      Text(
                        'Adicionado em ${formatShortLocalDate(item.addedAt)}',
                        style: AppTextStyles.small.withColor(AppColors.subtitle),
                      ),
                      CanButton(
                        label: 'Remover',
                        semanticLabel: 'Remover ${game.title} da lista de desejos',
                        style: CanButtonStyle.subtle,
                        textStyle: AppTextStyles.small.emphasized,
                        horizontalPadding: 8,
                        iconSize: 16,
                        leadingIcon: LucideIcons.x,
                        leadingIconColor: AppColors.destructive,
                        onPressed: onRemove,
                      ),
                    ],
                  ),
                ],
              ),
              if (game.genres.isNotEmpty)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'GÊNEROS: ', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                      TextSpan(text: game.genreNames),
                    ],
                  ),
                  style: AppTextStyles.small,
                ),
              Wrap(
                spacing: 24,
                runSpacing: 4,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: isGameReleased(game) ? 'LANÇAMENTO: ' : 'LANÇAMENTO PREVISTO: ',
                          style: AppTextStyles.small.withColor(AppColors.subtitle),
                        ),
                        TextSpan(text: game.releaseDate == null ? 'Não informado' : formatShortDate(game.releaseDate!)),
                      ],
                    ),
                    style: AppTextStyles.small,
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'ANÁLISES: ', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                        if (game.reviewSummary case final reviewSummary?)
                          buildReviewSummarySpan(reviewSummary, countSuffix: '')
                        else
                          TextSpan(
                            text: isGameReleased(game) ? 'Não informadas' : 'Depois do lançamento',
                            style: AppTextStyles.small.withColor(AppColors.subtitle),
                          ),
                      ],
                    ),
                    style: AppTextStyles.small,
                  ),
                ],
              ),
              if (game.tags.isNotEmpty)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text('MARCADORES:', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                    for (final tag in game.tags.take(_tagsShown)) TagChip(tag),
                  ],
                ),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (purchaseOption.canBuy && !isInLibrary) PriceTag(game: game),
                  _buildMainAction(context),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return DragTarget<String>(
      // Só aceita linhas desta lista, e não a própria linha.
      onWillAcceptWithDetails: (details) {
        final willAccept = details.data != game.id;
        if (willAccept) {
          onDragHover(true);
        }
        return willAccept;
      },
      onLeave: (_) => onDragHover(false),
      onAcceptWithDetails: (details) => onDropped(details.data),
      builder: (context, candidateData, rejectedData) {
        final card = AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: isBeingDragged ? 0.5 : 1,
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.card,
              borderRadius: AppRadii.largeAll,
              boxShadow: AppShadows.soft,
            ),
            child: isDropTarget
                ? DashedBorderBox(
                    color: AppColors.primaryFocus,
                    strokeWidth: 2,
                    padding: const EdgeInsets.all(16),
                    child: rowContent,
                  )
                : Padding(padding: const EdgeInsets.all(16), child: rowContent),
          ),
        );
        return card;
      },
    );
  }
}

// O botão continua focável no topo ou no fim da lista, então o foco não se
// perde depois do último movimento.
class _MoveButton extends StatelessWidget {
  const _MoveButton({
    required this.gameTitle,
    required this.direction,
    required this.isUnavailable,
    required this.onMove,
  });

  final String gameTitle;
  final MoveDirection direction;
  final bool isUnavailable;
  final ValueChanged<MoveDirection> onMove;

  @override
  Widget build(BuildContext context) {
    return CanIconButton(
      icon: direction == MoveDirection.up ? LucideIcons.chevronUp : LucideIcons.chevronDown,
      semanticLabel: 'Mover $gameTitle para ${direction == MoveDirection.up ? 'cima' : 'baixo'}',
      isRound: false,
      hasBorder: false,
      color: AppColors.subtitle,
      hoverColor: AppColors.title,
      hoverBackground: AppColors.panel,
      isEnabled: !isUnavailable,
      onPressed: () => onMove(direction),
    );
  }
}

/// Alça de arrastar, só para o mouse. A imagem do arraste mostra o jogo levado.
class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.item, required this.onDragStarted, required this.onDragEnded});

  final WishlistItem item;
  final VoidCallback onDragStarted;
  final VoidCallback onDragEnded;

  @override
  Widget build(BuildContext context) {
    final handle = Container(
      width: AppSizes.minTarget,
      height: AppSizes.minTarget,
      alignment: Alignment.center,
      child: const Icon(LucideIcons.gripHorizontal, size: 24, color: AppColors.subtitle),
    );
    return ExcludeSemantics(
      child: Tooltip(
        message: 'Arraste para mudar a posição',
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: Draggable<String>(
            data: item.game.id,
            onDragStarted: onDragStarted,
            onDragEnd: (_) => onDragEnded(),
            onDraggableCanceled: (_, _) => onDragEnded(),
            dragAnchorStrategy: (draggable, context, position) => const Offset(24, 24),
            feedback: _DragFeedback(item: item),
            child: handle,
          ),
        ),
      ),
    );
  }
}

class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.item});

  final WishlistItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: AppRadii.largeAll,
          boxShadow: AppShadows.strong,
        ),
        child: Row(
          spacing: 12,
          children: [
            const Icon(LucideIcons.gripHorizontal, size: 24, color: AppColors.title),
            SizedBox(
              width: 128,
              child: ClipRRect(
                borderRadius: AppRadii.mediumAll,
                child: GameCover(imageUrl: item.game.coverImageUrl),
              ),
            ),
            Expanded(child: Text(item.game.title, style: AppTextStyles.large.emphasized)),
          ],
        ),
      ),
    );
  }
}
