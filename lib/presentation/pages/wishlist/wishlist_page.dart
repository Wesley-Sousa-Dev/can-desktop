import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/rules/wishlist_rules.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/status_message.dart';
import 'wishlist_widgets.dart';

class WishlistPage extends StatelessWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => context.read<CreateCollectionGamesCubit>()(context.read<WishlistCubit>()),
      child: const _WishlistView(),
    );
  }
}

class _WishlistView extends StatefulWidget {
  const _WishlistView();

  @override
  State<_WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<_WishlistView> {
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'wishlist-search');
  final FocusNode _emptyStateHeadingFocusNode = FocusNode(debugLabel: 'wishlist-empty');
  final Map<String, FocusNode> _titleFocusNodes = {};
  WishlistFilters _filters = const WishlistFilters();
  WishlistSortOrder _sortOrder = WishlistSortOrder.custom;
  String _statusMessage = '';
  String? _draggedGameId;
  String? _dropTargetGameId;

  FocusNode _titleFocusNodeOf(String gameId) =>
      _titleFocusNodes.putIfAbsent(gameId, () => FocusNode(debugLabel: gameId));

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _emptyStateHeadingFocusNode.dispose();
    for (final focusNode in _titleFocusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _clearSearchAndFilters() {
    setState(() {
      _filters = const WishlistFilters();
      _statusMessage = 'Busca e filtros limpos.';
    });
    _searchFocusNode.requestFocus();
  }

  void _changeSortOrder(WishlistSortOrder sortOrder) {
    setState(() {
      _sortOrder = sortOrder;
      _statusMessage = 'Lista ordenada por “${sortOrder.label}”.';
    });
  }

  void _moveItem(WishlistItem item, WishlistItem targetItem, int totalItems) {
    context.read<WishlistCubit>().move(item.game.id, targetItem.game.id).catchError((Object error) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Não foi possível mudar a posição de ${item.game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}';
        });
      }
    });
    // O jogo toma o lugar do alvo, então a nova posição é a que o alvo tinha.
    setState(() => _statusMessage = '${item.game.title} agora está na posição ${targetItem.position} de $totalItems.');
  }

  // A linha de cada jogo tem chave própria, então o foco continua na mesma
  // seta depois de mover, para dar para apertar de novo.
  void _moveItemByOnePosition(WishlistItem item, MoveDirection direction, List<WishlistItem> allItems) {
    final neighborIndex = item.position - 1 + (direction == MoveDirection.up ? -1 : 1);
    if (neighborIndex < 0 || neighborIndex >= allItems.length) {
      return;
    }
    _moveItem(item, allItems[neighborIndex], allItems.length);
  }

  // Depois de remover, o foco vai para o jogo seguinte (ou o anterior, se era
  // o último). Sem jogos na tela, vai para a mensagem de lista vazia.
  void _removeItem(WishlistItem item, List<WishlistItem> visibleItems) {
    final visibleIndex = visibleItems.indexWhere((visibleItem) => visibleItem.game.id == item.game.id);
    final nextFocusedItem = visibleIndex + 1 < visibleItems.length
        ? visibleItems[visibleIndex + 1]
        : (visibleIndex > 0 ? visibleItems[visibleIndex - 1] : null);
    setState(() => _statusMessage = '${item.game.title} foi removido da lista de desejos.');
    context.read<WishlistCubit>().remove(item.game.id).catchError((Object error) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Não foi possível remover ${item.game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}';
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      (nextFocusedItem == null ? _emptyStateHeadingFocusNode : _titleFocusNodeOf(nextFocusedItem.game.id))
          .requestFocus();
    });
  }

  void _addToCart(WishlistItem item) {
    setState(() => _statusMessage = '${item.game.title} foi adicionado ao carrinho.');
    context.read<CartCubit>().add(item.game).catchError((Object error) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Não foi possível adicionar ${item.game.title} ao carrinho. ${AppException.describe(error, fallback: 'Tente de novo.')}';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CollectionGamesCubit>().state;
    final session = context.watch<SessionCubit>().state;
    final cart = context.watch<CartCubit>().state;
    final library = context.watch<LibraryCubit>().state;

    // A lista vem da API depois que a tela abre. Sem esta espera, a tela
    // piscaria "lista vazia" antes de carregar.
    if (state.viewState != CollectionViewState.ready || session is! SessionSignedIn) {
      return CollectionPageState(
        viewState: state.viewState == CollectionViewState.ready ? CollectionViewState.loading : state.viewState,
        title: 'Sua lista de desejos',
        loadingText: 'Carregando lista de desejos...',
        signInText:
            'A lista de desejos fica guardada na sua conta. Entre para salvar os jogos que quer comprar depois.',
        onRetry: context.read<CollectionGamesCubit>().retry,
      );
    }

    final allItems = buildWishlistItems(state.entries, state.games);
    final visibleItems = sortWishlistItems(filterWishlistItems(allItems, _filters), _sortOrder);
    final hasSearchOrFilters = hasActiveWishlistSearchOrFilters(_filters);
    final canReorder = _sortOrder == WishlistSortOrder.custom && !hasSearchOrFilters && allItems.length > 1;
    final resultCountText = hasSearchOrFilters
        ? 'Mostrando ${visibleItems.length} de ${formatGameCount(allItems.length)}'
        : formatGameCount(allItems.length);

    return PageScaffold(
      title: 'Lista de desejos',
      gap: 20,
      children: [
        Row(
          spacing: 20,
          children: [
            Avatar(fullName: session.user.fullName, size: AvatarSize.large),
            Expanded(child: PageTitle('Lista de desejos de ${session.user.nickname}')),
          ],
        ),
        if (allItems.isNotEmpty)
          WishlistToolbar(
            filters: _filters,
            sortOrder: _sortOrder,
            searchFocusNode: _searchFocusNode,
            onFiltersChange: (filters) => setState(() => _filters = filters),
            onSortOrderChange: _changeSortOrder,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (allItems.isNotEmpty) ResultCount(resultCountText),
            const SizedBox(width: 24),
            // Confirmações das ações, anunciadas pelo leitor de tela (WCAG 4.1.3).
            Expanded(child: StatusMessage(_statusMessage, textAlign: TextAlign.right)),
          ],
        ),
        if (allItems.length > 1) _ReorderHint(sortOrder: _sortOrder, hasSearchOrFilters: hasSearchOrFilters),
        if (allItems.isEmpty)
          EmptyState(
            icon: LucideIcons.heart,
            title: 'Sua lista de desejos está vazia',
            titleFocusNode: _emptyStateHeadingFocusNode,
            message:
                'Achou um jogo para comprar depois? Use o botão “Lista de desejos” na página dele e ele aparece aqui.',
            actions: [
              CanButton(
                label: 'Explorar a loja',
                isLink: true,
                horizontalPadding: 16,
                onPressed: () => context.go(AppRoutes.store),
              ),
            ],
          ),
        if (allItems.isNotEmpty && visibleItems.isEmpty)
          EmptyState(
            icon: LucideIcons.searchX,
            title: 'Nenhum jogo encontrado',
            titleFocusNode: _emptyStateHeadingFocusNode,
            message: 'Nenhum jogo da sua lista combina com a busca e os filtros escolhidos.',
            actions: [
              CanButton(label: 'Limpar busca e filtros', horizontalPadding: 16, onPressed: _clearSearchAndFilters),
            ],
          ),
        if (visibleItems.isNotEmpty)
          Semantics(
            container: true,
            label: 'Jogos da lista de desejos',
            // Cada item é lido sozinho, e não fundido num texto só com o rótulo do grupo.
            explicitChildNodes: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final (visibleIndex, item) in visibleItems.indexed)
                  WishlistItemRow(
                    key: ValueKey(item.game.id),
                    item: item,
                    canReorder: canReorder,
                    isFirst: visibleIndex == 0,
                    isLast: visibleIndex == visibleItems.length - 1,
                    isInCart: cart.contains(item.game.id),
                    isInLibrary: library.contains(item.game.id),
                    isBeingDragged: _draggedGameId == item.game.id,
                    isDropTarget: _dropTargetGameId == item.game.id && _draggedGameId != item.game.id,
                    titleFocusNode: _titleFocusNodeOf(item.game.id),
                    onMove: (direction) => _moveItemByOnePosition(item, direction, allItems),
                    onRemove: () => _removeItem(item, visibleItems),
                    onAddToCart: () => _addToCart(item),
                    onDragStarted: () => setState(() => _draggedGameId = item.game.id),
                    onDragEnded: () => setState(() {
                      _draggedGameId = null;
                      _dropTargetGameId = null;
                    }),
                    onDragHover: (isHovering) => setState(() => _dropTargetGameId = isHovering ? item.game.id : null),
                    onDropped: (draggedGameId) {
                      final draggedItem = allItems.where((candidate) => candidate.game.id == draggedGameId).firstOrNull;
                      if (draggedItem != null && draggedItem.game.id != item.game.id) {
                        _moveItem(draggedItem, item, allItems.length);
                      }
                      setState(() {
                        _draggedGameId = null;
                        _dropTargetGameId = null;
                      });
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Explica como mudar a ordem, ou por que as setas de posição sumiram.
class _ReorderHint extends StatelessWidget {
  const _ReorderHint({required this.sortOrder, required this.hasSearchOrFilters});

  final WishlistSortOrder sortOrder;
  final bool hasSearchOrFilters;

  @override
  Widget build(BuildContext context) {
    final hintStyle = AppTextStyles.small.withColor(AppColors.subtitle);
    if (sortOrder != WishlistSortOrder.custom) {
      return Text('Para mudar a ordem dos jogos, escolha “Posição personalizada” em Ordenar por.', style: hintStyle);
    }
    if (hasSearchOrFilters) {
      return Text('Para mudar a ordem dos jogos, limpe a busca e os filtros.', style: hintStyle);
    }
    return Text(
      'Use as setas ao lado de cada jogo para mudar a ordem. Com o mouse, você também pode arrastar pela alça.',
      style: hintStyle,
    );
  }
}
