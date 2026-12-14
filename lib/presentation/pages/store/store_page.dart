import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/catalog_usecases.dart';
import '../../navigation/app_routes.dart';
import '../../state/catalog/page_data_cubit.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/store/store_toolbar.dart';
import '../../widgets/ui/page_states.dart';
import 'store_sections.dart';

/// Loja: recomendações, ofertas especiais, gêneros e abas do catálogo. Uma chamada
/// só à API (GET /games) alimenta todas as vitrines.
class StorePage extends StatefulWidget {
  const StorePage({super.key, this.initialSection});

  /// Seção para onde a tela rola ao abrir, vinda da barra da loja de outra tela.
  final StoreSection? initialSection;

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final Map<StoreSection, GlobalKey> _sectionKeys = {
    for (final section in StoreSection.values) section: GlobalKey(debugLabel: section.name),
  };
  bool _hasScrolledToInitialSection = false;

  void _scrollToSection(StoreSection section) {
    final sectionContext = _sectionKeys[section]?.currentContext;
    if (sectionContext == null) {
      return;
    }
    final animationsEnabled = !MediaQuery.disableAnimationsOf(context);
    Scrollable.ensureVisible(
      sectionContext,
      duration: animationsEnabled ? const Duration(milliseconds: 300) : Duration.zero,
      curve: Curves.easeInOut,
    );
  }

  void _scrollToInitialSectionOnce() {
    final initialSection = widget.initialSection;
    if (initialSection == null || _hasScrolledToInitialSection) {
      return;
    }
    _hasScrolledToInitialSection = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSection(initialSection));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PageDataCubit<StoreShowcase>>().state;
    return switch (state) {
      PageDataFailure() => LoadErrorView(onRetry: context.read<PageDataCubit<StoreShowcase>>().load),
      PageDataLoaded(data: final showcase) => _buildStore(showcase),
      _ => PageScaffold(
        title: 'Loja de jogos',
        children: [
          StoreToolbar(onSectionSelected: _scrollToSection),
          const LoadingText('Carregando a loja...'),
        ],
      ),
    };
  }

  Widget _buildStore(StoreShowcase showcase) {
    _scrollToInitialSectionOnce();
    return PageScaffold(
      title: 'Loja de jogos',
      gap: 48,
      children: [
        StoreToolbar(onSectionSelected: _scrollToSection),
        FeaturedCarousel(key: _sectionKeys[StoreSection.featured], games: showcase.featuredGames),
        SpecialOffersSection(key: _sectionKeys[StoreSection.specialOffers], games: showcase.specialOffers),
        GenreBrowseSection(key: _sectionKeys[StoreSection.genres], genres: showcase.genres),
        CatalogTabs(
          key: _sectionKeys[StoreSection.catalog],
          tabs: [
            CatalogTabData(
              id: 'recommended',
              // "Recomendados" já é o carrossel do topo. As abas recortam o
              // catálogo por preço, e esta é a que não tem limite.
              label: 'Todos os preços',
              games: showcase.recommendedGames,
              emptyMessage: 'Nenhuma oferta no momento.',
            ),
            CatalogTabData(
              id: 'budget',
              label: r'Até R$ 20',
              games: showcase.budgetGames,
              emptyMessage: r'Nenhuma oferta até R$ 20 no momento.',
            ),
            CatalogTabData(
              id: 'mid-range',
              label: r'De R$ 20 a R$ 50',
              games: showcase.midRangeGames,
              emptyMessage: r'Nenhuma oferta entre R$ 20 e R$ 50 no momento.',
            ),
          ],
        ),
      ],
    );
  }
}
