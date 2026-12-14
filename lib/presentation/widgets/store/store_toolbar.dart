import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/rules/catalog_rules.dart';
import '../../../domain/usecases/catalog_usecases.dart';
import '../../navigation/app_routes.dart';
import '../../state/catalog/search_cubits.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../game/game_cover.dart';
import '../game/price_tag.dart';
import '../ui/pressable.dart';

const List<(StoreSection, String)> _storeSectionLinks = [
  (StoreSection.featured, 'Recomendados'),
  (StoreSection.specialOffers, 'Ofertas'),
  (StoreSection.genres, 'Gêneros'),
  (StoreSection.catalog, 'Catálogo'),
];

/// Barra da loja, como a da Steam: atalhos para as seções e a busca.
class StoreToolbar extends StatelessWidget {
  const StoreToolbar({super.key, this.onSectionSelected});

  /// Na própria loja, rola até a seção; nas outras telas, abre a loja nela.
  final ValueChanged<StoreSection>? onSectionSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.medium,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            container: true,
            label: 'Seções da loja',
            child: Row(
              children: [
                for (final (section, label) in _storeSectionLinks)
                  Pressable(
                    isLink: true,
                    onPressed: () => onSectionSelected != null
                        ? onSectionSelected!(section)
                        : context.go(AppRoutes.storeSection(section)),
                    builder: (context, state) => AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: state.isHovered ? AppColors.panel : Colors.transparent,
                        borderRadius: AppRadii.mediumAll,
                      ),
                      child: Text(
                        label,
                        style: AppTextStyles.medium.withColor(state.isHovered ? AppColors.title : AppColors.subtitle),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Até 384 px; na janela de 800 px, a busca encolhe para as seções caberem.
          Flexible(
            child: BlocProvider(
              create: (context) => SuggestionsCubit(context.read<SuggestStoreGames>()),
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 384), child: const StoreSearch()),
            ),
          ),
        ],
      ),
    );
  }
}

// Busca da loja com sugestões, como a da Steam: os jogos aparecem enquanto a
// pessoa digita, antes de enviar. Segue o padrão "combobox" do W3C: o foco
// fica no campo, e as setas destacam uma sugestão.
class StoreSearch extends StatefulWidget {
  const StoreSearch({super.key});

  @override
  State<StoreSearch> createState() => _StoreSearchState();
}

class _StoreSearchState extends State<StoreSearch> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'store-search');
  final OverlayPortalController _popupController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final Object _tapRegionGroup = Object();
  bool _isPopupOpen = false;
  int _activeIndex = -1;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleSearchTermChange);
    // Fecha quando o foco sai do campo, para não cobrir o resto da tela.
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _closePopup();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _trimmedSearchTerm => _controller.text.trim();

  bool get _hasSearchTermForSuggestions => normalizeForSearch(_controller.text).length >= minimumSuggestionLength;

  String _lastSearchTerm = '';

  void _handleSearchTermChange() {
    if (_controller.text == _lastSearchTerm) {
      return;
    }
    _lastSearchTerm = _controller.text;
    setState(() {
      _isPopupOpen = true;
      _activeIndex = -1;
    });
    if (_hasSearchTermForSuggestions) {
      context.read<SuggestionsCubit>().requestSuggestions(_controller.text);
    }
  }

  // As sugestões antigas somem assim que o termo muda, para nenhuma seta
  // escolher um jogo que não combina mais.
  List<GameShowcase> _visibleSuggestions(SuggestionsState suggestions) {
    final isWaiting = suggestions.searchTerm != _trimmedSearchTerm;
    return _hasSearchTermForSuggestions && !isWaiting ? suggestions.games : const [];
  }

  void _closePopup() {
    if (_isPopupOpen || _activeIndex != -1) {
      setState(() {
        _isPopupOpen = false;
        _activeIndex = -1;
      });
    }
  }

  void _openGame(GameShowcase game) {
    _closePopup();
    context.go(AppRoutes.game(game.id));
  }

  void _submitSearch() {
    _closePopup();
    context.go(AppRoutes.searchFor(searchTerm: _controller.text));
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final suggestions = _visibleSuggestions(context.read<SuggestionsCubit>().state);
    final isPopupVisible = _isPopupOpen && suggestions.isNotEmpty;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp) {
      if (suggestions.isEmpty) {
        return KeyEventResult.ignored;
      }
      final lastIndex = suggestions.length - 1;
      setState(() {
        _isPopupOpen = true;
        if (key == LogicalKeyboardKey.arrowDown) {
          _activeIndex = _activeIndex >= lastIndex ? 0 : _activeIndex + 1;
        } else {
          _activeIndex = _activeIndex <= 0 ? lastIndex : _activeIndex - 1;
        }
      });
      return KeyEventResult.handled;
    }

    // Com as sugestões abertas, o Esc só as fecha. Sem elas, apaga o texto,
    // como o campo de busca do navegador.
    if (key == LogicalKeyboardKey.escape) {
      if (isPopupVisible) {
        _closePopup();
      } else {
        _controller.clear();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      // Com uma sugestão destacada, abre o jogo; sem ela, faz a busca completa.
      if (isPopupVisible && _activeIndex >= 0) {
        _openGame(suggestions[_activeIndex]);
      } else {
        _submitSearch();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _describeSuggestions(SuggestionsState suggestions) {
    if (!_isPopupOpen || !_hasSearchTermForSuggestions) {
      return '';
    }
    if (suggestions.searchTerm != _trimmedSearchTerm) {
      return 'Buscando jogos...';
    }
    final count = suggestions.games.length;
    if (count == 0) {
      return 'Nenhum jogo encontrado. Aperte Enter para ver a pesquisa completa.';
    }
    final suggestionCount = count == 1 ? '1 sugestão' : '$count sugestões';
    return '$suggestionCount. Use as setas para cima e para baixo para escolher.';
  }

  @override
  Widget build(BuildContext context) {
    final suggestionsState = context.watch<SuggestionsCubit>().state;
    final suggestions = _visibleSuggestions(suggestionsState);
    final isPopupVisible = _isPopupOpen && suggestions.isNotEmpty;
    if (isPopupVisible && !_popupController.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _popupController.show());
    } else if (!isPopupVisible && _popupController.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _popupController.hide());
    }

    const inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.horizontal(left: AppRadii.medium),
      borderSide: BorderSide(color: AppColors.borderInput),
    );

    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: (_) => _closePopup(),
      child: CompositedTransformTarget(
        link: _layerLink,
        child: OverlayPortal(
          controller: _popupController,
          overlayChildBuilder: (context) => _SuggestionsPopup(
            layerLink: _layerLink,
            tapRegionGroup: _tapRegionGroup,
            suggestions: suggestions,
            activeIndex: _activeIndex,
            onHoverOption: (index) => setState(() => _activeIndex = index),
            onOpenGame: _openGame,
            onShowAllResults: _submitSearch,
          ),
          child: Row(
            children: [
              Expanded(
                child: FocusRing(
                  isVisible: _focusNode.hasFocus,
                  borderRadius: const BorderRadius.horizontal(left: AppRadii.medium),
                  child: Focus(
                    onKeyEvent: _handleKey,
                    skipTraversal: true,
                    canRequestFocus: false,
                    child: Semantics(
                      label: 'Buscar jogos na loja',
                      hint: _describeSuggestions(suggestionsState),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        // No desktop, o campo perde o foco quando o mouse aperta fora dele, e
                        // perder o foco fecha as sugestões antes de o clique terminar. No mesmo
                        // grupo de toque, as sugestões contam como parte do campo.
                        groupId: _tapRegionGroup,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: AppTextStyles.medium,
                        cursorColor: AppColors.primaryFocus,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          hintText: 'Buscar na loja',
                          hintStyle: AppTextStyles.medium.withColor(AppColors.placeholder),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: inputBorder,
                          enabledBorder: inputBorder,
                          focusedBorder: inputBorder,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Pressable(
                onPressed: _submitSearch,
                semanticLabel: 'Buscar',
                borderRadius: const BorderRadius.horizontal(right: AppRadii.medium),
                builder: (context, state) => AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: AppSizes.minTarget,
                  height: AppSizes.minTarget,
                  decoration: BoxDecoration(
                    color: state.isHovered ? AppColors.primaryHover : AppColors.primary,
                    borderRadius: const BorderRadius.horizontal(right: AppRadii.medium),
                  ),
                  child: const Icon(LucideIcons.search, size: 20, color: AppColors.title),
                ),
              ),
              // Quantas sugestões apareceram, para quem usa leitor de tela.
              Semantics(
                liveRegion: true,
                label: _describeSuggestions(suggestionsState),
                child: const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionsPopup extends StatelessWidget {
  const _SuggestionsPopup({
    required this.layerLink,
    required this.tapRegionGroup,
    required this.suggestions,
    required this.activeIndex,
    required this.onHoverOption,
    required this.onOpenGame,
    required this.onShowAllResults,
  });

  final LayerLink layerLink;
  final Object tapRegionGroup;
  final List<GameShowcase> suggestions;
  final int activeIndex;
  final ValueChanged<int> onHoverOption;
  final ValueChanged<GameShowcase> onOpenGame;
  final VoidCallback onShowAllResults;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: layerLink,
        targetAnchor: Alignment.bottomRight,
        followerAnchor: Alignment.topRight,
        offset: const Offset(0, 8),
        child: TapRegion(
          groupId: tapRegionGroup,
          child: Container(
            width: 448,
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.panel,
              borderRadius: AppRadii.largeAll,
              boxShadow: AppShadows.strong,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Resultados da pesquisa',
                    style: AppTextStyles.small.emphasized.withColor(AppColors.subtitle),
                  ),
                ),
                for (final (index, game) in suggestions.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: MouseRegion(
                      onHover: (_) {
                        if (activeIndex != index) {
                          onHoverOption(index);
                        }
                      },
                      child: Pressable(
                        isLink: true,
                        isFocusable: false,
                        isSelected: index == activeIndex,
                        showFocusRing: false,
                        onPressed: () => onOpenGame(game),
                        builder: (context, state) {
                          final isActive = index == activeIndex;
                          return Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isActive ? AppColors.primaryHover : AppColors.card,
                              borderRadius: AppRadii.mediumAll,
                              border: Border.all(
                                color: isActive ? AppColors.primaryFocus : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              spacing: 12,
                              children: [
                                SizedBox(
                                  width: 96,
                                  child: ClipRRect(
                                    borderRadius: AppRadii.smallAll,
                                    child: GameCover(imageUrl: game.coverImageUrl),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    spacing: 4,
                                    children: [
                                      Text(game.title, style: AppTextStyles.medium.emphasized),
                                      PriceTag(game: game),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Pressable(
                  isLink: true,
                  isFocusable: false,
                  onPressed: onShowAllResults,
                  builder: (context, state) => AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: AppSizes.minTarget,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: state.isHovered ? AppColors.primaryHover : AppColors.card,
                      borderRadius: AppRadii.mediumAll,
                    ),
                    child: Text('Ver todos os resultados', style: AppTextStyles.medium),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
