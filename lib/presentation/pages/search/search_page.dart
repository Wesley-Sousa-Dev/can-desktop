import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../domain/rules/catalog_rules.dart';
import '../../state/catalog/search_cubits.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/catalog/catalog_widgets.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/game/game_card.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/status_message.dart';

String _describeResults(int count, String searchTerm) {
  final resultCount = count == 1 ? '1 resultado' : '$count resultados';
  final trimmedSearchTerm = searchTerm.trim();
  return trimmedSearchTerm.isEmpty ? resultCount : '$resultCount para “$trimmedSearchTerm”';
}

final List<SelectOption<CatalogSortOrder>> _sortOptions = [
  for (final sortOrder in CatalogSortOrder.values) SelectOption(sortOrder, sortOrder.label),
];

/// Pesquisa completa da loja: os resultados mudam enquanto a pessoa digita ou marca um filtro.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'search-page-term');

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _clearSearchAndFilters(SearchCubit cubit) {
    cubit.clearSearchAndFilters();
    _searchFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SearchCubit>();
    final state = cubit.state;
    final visibleGames = state.visibleGames;

    final statusText = state.isSearching
        ? 'Buscando...'
        : state.hasFailed
        ? 'Não foi possível buscar agora'
        : _describeResults(visibleGames.length, state.resultsSearchTerm);

    final filtersPanel = CatalogFiltersPanel(
      filters: state.filters,
      genreCounts: countGamesByGenre(state.games),
      genreLegend: 'Gêneros',
      onFiltersChange: cubit.changeFilters,
    );

    final Widget resultsBody;
    if (state.hasFailed && !state.isSearching) {
      resultsBody = const EmptyState(
        icon: LucideIcons.searchX,
        iconColor: AppColors.errorText,
        title: 'O servidor da Can não respondeu',
        message: 'Confira sua conexão e tente buscar de novo daqui a pouco.',
      );
    } else if (visibleGames.isNotEmpty) {
      resultsBody = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [for (final game in visibleGames) GameListItem(game: game)],
      );
    } else if (state.isSearching) {
      resultsBody = const SizedBox.shrink();
    } else {
      resultsBody = EmptyState(
        icon: LucideIcons.searchX,
        title: 'Nenhum jogo encontrado',
        message: 'Confira se o nome está certo, tente uma palavra mais curta ou tire alguns filtros.',
        actions: [
          CanButton(
            label: 'Limpar busca e filtros',
            horizontalPadding: 16,
            onPressed: () => _clearSearchAndFilters(cubit),
          ),
        ],
      );
    }

    final results = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [ResultCount(statusText), resultsBody],
    );

    return PageScaffold(
      title: 'Pesquisar na loja',
      gap: 24,
      children: [
        const PageTitle('Pesquisar na loja'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              Expanded(
                child: SearchField(
                  label: 'Buscar pelo nome do jogo',
                  value: state.filters.searchTerm,
                  placeholder: 'Ex.: portal',
                  focusNode: _searchFocusNode,
                  onChanged: (searchTerm) => cubit.changeFilters(state.filters.copyWith(searchTerm: searchTerm)),
                ),
              ),
              SizedBox(
                width: 256,
                child: SelectField<CatalogSortOrder>(
                  label: 'Ordenar por',
                  value: state.sortOrder,
                  options: _sortOptions,
                  onChanged: cubit.changeSortOrder,
                ),
              ),
            ],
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
