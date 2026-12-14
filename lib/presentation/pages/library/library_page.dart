import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/date_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/genre.dart';
import '../../../domain/rules/library_rules.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/filled_icons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/pressable.dart';
import '../../widgets/ui/status_message.dart';

enum LibraryLayout { grid, list }

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => context.read<CreateCollectionGamesCubit>()(context.read<LibraryCubit>()),
      child: const _LibraryView(),
    );
  }
}

class _LibraryView extends StatefulWidget {
  const _LibraryView();

  @override
  State<_LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<_LibraryView> {
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'library-search');
  LibraryFilters _filters = const LibraryFilters();

  // Por padrão, os jogos mais recentes primeiro: quem acabou de comprar já
  // encontra os jogos novos no topo.
  LibrarySortOrder _sortOrder = LibrarySortOrder.recentActivity;
  LibraryLayout _layout = LibraryLayout.grid;
  String _statusMessage = '';

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _playGame(LibraryItem item) {
    setState(() => _statusMessage = 'Abrindo ${item.game.title}. Bom jogo!');
    context.read<LibraryCubit>().markPlayed(item.game.id).catchError((Object error) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Não foi possível registrar a partida de ${item.game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}';
        });
      }
    });
  }

  void _clearFilters() {
    setState(() {
      _filters = const LibraryFilters();
      _statusMessage = 'Busca e filtro limpos.';
    });
    _searchFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CollectionGamesCubit>().state;
    final session = context.watch<SessionCubit>().state;
    // A biblioteca vem da API depois que a tela abre. Sem esta espera, a tela
    // piscaria "biblioteca vazia" antes de carregar.
    if (state.viewState != CollectionViewState.ready || session is! SessionSignedIn) {
      return CollectionPageState(
        viewState: state.viewState == CollectionViewState.ready ? CollectionViewState.loading : state.viewState,
        title: 'Sua biblioteca',
        loadingText: 'Carregando biblioteca...',
        signInText: 'A biblioteca guarda os jogos que você comprou. Entre para ver e jogar.',
        onRetry: context.read<CollectionGamesCubit>().retry,
      );
    }

    final allItems = buildLibraryItems(state.entries, state.games);
    final visibleItems = sortLibraryItems(filterLibraryItems(allItems, _filters), _sortOrder);
    final hasFilters = hasActiveLibraryFilters(_filters);
    final resultCountText = hasFilters
        ? 'Mostrando ${visibleItems.length} de ${formatGameCount(allItems.length)}'
        : formatGameCount(allItems.length);

    return PageScaffold(
      title: 'Biblioteca',
      gap: 20,
      children: [
        Row(
          spacing: 20,
          children: [
            Avatar(fullName: session.user.fullName, size: AvatarSize.large),
            Expanded(child: PageTitle('Biblioteca de ${session.user.nickname}')),
          ],
        ),
        if (allItems.isNotEmpty)
          _LibraryToolbar(
            filters: _filters,
            sortOrder: _sortOrder,
            layout: _layout,
            genres: listGenresInLibrary(allItems),
            searchFocusNode: _searchFocusNode,
            onFiltersChange: (filters) => setState(() => _filters = filters),
            onSortOrderChange: (sortOrder) => setState(() => _sortOrder = sortOrder),
            onLayoutChange: (layout) => setState(() => _layout = layout),
          ),
        if (allItems.isEmpty)
          EmptyState(
            icon: LucideIcons.gamepad2,
            title: 'Sua biblioteca está vazia',
            message: 'Os jogos que você comprar aparecem aqui, prontos para jogar.',
            actions: [
              CanButton(
                label: 'Explorar a loja',
                isLink: true,
                horizontalPadding: 16,
                onPressed: () => context.go(AppRoutes.store),
              ),
            ],
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 24,
            children: [
              Semantics(header: true, child: Text('TODOS OS JOGOS', style: AppTextStyles.xLarge.trackingWide)),
              Padding(padding: const EdgeInsets.only(bottom: 2), child: ResultCount(resultCountText)),
              // Confirmações das ações, anunciadas pelo leitor de tela (WCAG 4.1.3).
              Expanded(child: StatusMessage(_statusMessage, textAlign: TextAlign.right)),
            ],
          ),
          if (visibleItems.isEmpty)
            EmptyState(
              icon: LucideIcons.searchX,
              title: 'Nenhum jogo encontrado',
              message: 'Nenhum jogo da biblioteca combina com a busca e o gênero escolhidos.',
              actions: [CanButton(label: 'Limpar busca e filtro', horizontalPadding: 16, onPressed: _clearFilters)],
            )
          else if (_layout == LibraryLayout.grid)
            CanGrid(
              columns: context.isLargeWindow ? 4 : 3,
              children: [
                for (final item in visibleItems)
                  _LibraryGameCard(
                    key: ValueKey(item.game.id),
                    item: item,
                    layout: _layout,
                    onPlay: () => _playGame(item),
                  ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final item in visibleItems)
                  _LibraryGameCard(
                    key: ValueKey(item.game.id),
                    item: item,
                    layout: _layout,
                    onPlay: () => _playGame(item),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

final List<SelectOption<LibrarySortOrder>> _sortOptions = [
  for (final sortOrder in LibrarySortOrder.values) SelectOption(sortOrder, sortOrder.label),
];

/// Barra da biblioteca: busca, gênero, ordenação e o modo de exibição.
class _LibraryToolbar extends StatelessWidget {
  const _LibraryToolbar({
    required this.filters,
    required this.sortOrder,
    required this.layout,
    required this.genres,
    required this.searchFocusNode,
    required this.onFiltersChange,
    required this.onSortOrderChange,
    required this.onLayoutChange,
  });

  final LibraryFilters filters;
  final LibrarySortOrder sortOrder;
  final LibraryLayout layout;
  final List<Genre> genres;
  final FocusNode searchFocusNode;
  final ValueChanged<LibraryFilters> onFiltersChange;
  final ValueChanged<LibrarySortOrder> onSortOrderChange;
  final ValueChanged<LibraryLayout> onLayoutChange;

  @override
  Widget build(BuildContext context) {
    final genreOptions = <SelectOption<GenreId?>>[
      const SelectOption(null, 'Todos os gêneros'),
      for (final genre in genres) SelectOption(genre.id, genre.name),
    ];
    return Semantics(
      container: true,
      label: 'Buscar e filtrar a biblioteca',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 12,
        children: [
          Expanded(
            child: SearchField(
              label: 'Buscar na biblioteca',
              value: filters.searchTerm,
              placeholder: 'Nome ou gênero',
              focusNode: searchFocusNode,
              onChanged: (searchTerm) => onFiltersChange(filters.copyWith(searchTerm: searchTerm)),
            ),
          ),
          SizedBox(
            width: 192,
            child: SelectField<GenreId?>(
              label: 'Gênero',
              value: filters.genreId,
              options: genreOptions,
              onChanged: (genreId) => onFiltersChange(filters.copyWith(genreId: () => genreId)),
            ),
          ),
          SizedBox(
            width: 240,
            child: SelectField<LibrarySortOrder>(
              label: 'Ordenar por',
              value: sortOrder,
              options: _sortOptions,
              onChanged: onSortOrderChange,
            ),
          ),
          // Botões de alternância: o leitor de tela ouve qual modo está ativo.
          Semantics(
            container: true,
            label: 'Modo de exibição',
            // A borda é desenhada por cima dos botões, e não em volta: assim
            // cada um tem os 44 px de altura e o grupo fica alinhado aos seletores.
            child: Container(
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: AppColors.borderInput),
                borderRadius: AppRadii.mediumAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (option, label, icon) in const [
                    (LibraryLayout.grid, 'Grade', LucideIcons.layoutGrid),
                    (LibraryLayout.list, 'Lista', LucideIcons.list),
                  ])
                    Pressable(
                      onPressed: () => onLayoutChange(option),
                      isToggled: layout == option,
                      builder: (context, state) {
                        final isActive = layout == option;
                        final color = isActive || state.isHovered ? AppColors.title : AppColors.subtitle;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: AppSizes.minTarget,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: isActive ? AppColors.primary : AppColors.card,
                            borderRadius: option == LibraryLayout.grid
                                ? const BorderRadius.horizontal(left: AppRadii.medium)
                                : const BorderRadius.horizontal(right: AppRadii.medium),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              Icon(icon, size: 20, color: color),
                              Text(label, style: AppTextStyles.medium.emphasized.withColor(color)),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _describeLastPlayed(LibraryItem item) {
  final lastPlayedAt = item.lastPlayedAt;
  return lastPlayedAt != null
      ? 'Última vez: ${formatRelativeLocalDate(lastPlayedAt)}'
      : 'Adicionado: ${formatRelativeLocalDate(item.addedAt)}';
}

/// Card de um jogo da biblioteca, em grade (como a da Steam) ou em lista.
class _LibraryGameCard extends StatelessWidget {
  const _LibraryGameCard({super.key, required this.item, required this.layout, required this.onPlay});

  final LibraryItem item;
  final LibraryLayout layout;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final game = item.game;
    final isNew = isNewInLibrary(item);
    void openGame() => context.go(AppRoutes.game(game.id));

    // A capa repete o link do título, então fica fora do teclado e do leitor de tela.
    final cover = ExcludeSemantics(
      child: Pressable(
        isLink: true,
        isFocusable: false,
        onPressed: openGame,
        borderRadius: layout == LibraryLayout.list ? AppRadii.mediumAll : BorderRadius.zero,
        builder: (context, state) => ClipRRect(
          borderRadius: layout == LibraryLayout.list ? AppRadii.mediumAll : BorderRadius.zero,
          child: GameCover(imageUrl: game.coverImageUrl, isZoomed: state.isHovered),
        ),
      ),
    );
    final title = TextLink(
      label: game.title,
      style: AppTextStyles.medium.emphasized,
      color: AppColors.title,
      hoverColor: AppColors.primaryFocus,
      isAlwaysUnderlined: false,
      onPressed: openGame,
    );
    final playButton = CanButton(
      label: 'Jogar',
      semanticLabel: 'Jogar ${game.title}',
      style: CanButtonStyle.cta,
      horizontalPadding: 16,
      leading: const FilledPlayIcon(color: AppColors.onAccent),
      onPressed: onPlay,
    );

    if (layout == LibraryLayout.list) {
      final lastPlayedAt = item.lastPlayedAt;
      return Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: AppRadii.largeAll,
          boxShadow: AppShadows.soft,
        ),
        child: Row(
          spacing: 16,
          children: [
            SizedBox(width: 160, child: cover),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [title, if (isNew) const NewBadge()],
                  ),
                  Text(
                    'Na biblioteca desde ${formatShortLocalDate(item.addedAt)}'
                    '${lastPlayedAt != null ? ' · Última vez: ${formatRelativeLocalDate(lastPlayedAt)}' : ''}',
                    style: AppTextStyles.small.withColor(AppColors.subtitle),
                  ),
                ],
              ),
            ),
            playButton,
          ],
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cover,
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    title,
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (isNew) const NewBadge(),
                        Text(_describeLastPlayed(item), style: AppTextStyles.small.withColor(AppColors.subtitle)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 12), child: playButton),
        ],
      ),
    );
  }
}
