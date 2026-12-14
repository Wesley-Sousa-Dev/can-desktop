import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/formatting/date_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game_installation.dart';
import '../../../domain/entities/genre.dart';
import '../../../domain/rules/library_rules.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../state/installations/game_installations_cubit.dart';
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
  void initState() {
    super.initState();
    // Os instaladores dependem dos jogos comprados, então são buscados de novo
    // a cada vez que a biblioteca abre.
    context.read<GameInstallationsCubit>().load();
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  // Só um jogo instalado tem "Jogar": ele abre o executável e registra a
  // partida na API, para a ordem por atividade recente.
  Future<void> _playGame(LibraryItem item) async {
    try {
      await context.read<GameInstallationsCubit>().launch(item.game.id);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Não foi possível abrir ${item.game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}';
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _statusMessage = 'Abrindo ${item.game.title}. Bom jogo!');
    // O jogo já abriu: registrar a partida na API não precisa segurar a tela.
    unawaited(
      context.read<LibraryCubit>().markPlayed(item.game.id).catchError((Object error) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Não foi possível registrar a partida de ${item.game.title}. ${AppException.describe(error, fallback: 'Tente de novo.')}';
          });
        }
      }),
    );
  }

  Future<void> _installGame(LibraryItem item) async {
    final title = item.game.title;
    final installations = context.read<GameInstallationsCubit>();
    setState(() => _statusMessage = 'Baixando $title...');
    final outcome = await installations.install(item.game.id);
    if (!mounted) {
      return;
    }
    setState(() {
      _statusMessage = switch (outcome) {
        InstallOutcome.installed => '$title instalado. Já dá para jogar.',
        InstallOutcome.cancelled => 'Instalação de $title cancelada.',
        InstallOutcome.failed =>
          'Não foi possível instalar $title. ${installations.state.failures[item.game.id] ?? ''}'.trim(),
      };
    });
  }

  Future<void> _uninstallGame(LibraryItem item) async {
    final title = item.game.title;
    final installations = context.read<GameInstallationsCubit>();
    final isConfirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.backgroundBase.withValues(alpha: 0.85),
      builder: (dialogContext) => _UninstallDialog(gameTitle: title),
    );
    if (isConfirmed != true) {
      return;
    }
    String message;
    try {
      await installations.uninstall(item.game.id);
      message = '$title desinstalado. Ele continua na biblioteca para instalar de novo.';
    } on Object catch (error) {
      message = 'Não foi possível desinstalar $title. ${AppException.describe(error, fallback: 'Tente de novo.')}';
    }
    if (mounted) {
      setState(() => _statusMessage = message);
    }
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
    final installations = context.watch<GameInstallationsCubit>().state;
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

    Widget buildGameCard(LibraryItem item) {
      return _LibraryGameCard(
        key: ValueKey(item.game.id),
        item: item,
        layout: _layout,
        actions: _LibraryGameActions(
          gameTitle: item.game.title,
          status: installations.statusOf(item.game.id),
          onPlay: () => _playGame(item),
          onInstall: () => _installGame(item),
          onCancelInstallation: () => context.read<GameInstallationsCubit>().cancel(item.game.id),
          onUninstall: () => _uninstallGame(item),
          onRetry: () => context.read<GameInstallationsCubit>().load(),
        ),
      );
    }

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
              children: [for (final item in visibleItems) buildGameCard(item)],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final item in visibleItems) buildGameCard(item)],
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
  const _LibraryGameCard({super.key, required this.item, required this.layout, required this.actions});

  final LibraryItem item;
  final LibraryLayout layout;

  /// Jogar, instalar ou acompanhar a instalação.
  final Widget actions;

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
            // Largura fixa: a barra de progresso e o "Instalar" precisam de espaço.
            SizedBox(width: 224, child: actions),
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
          Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 12), child: actions),
        ],
      ),
    );
  }
}

// Qual controle é o principal em cada situação. Quando ele muda (o "Instalar"
// vira o "Cancelar", que vira o "Jogar"), o foco do teclado vai junto.
String _mainControlOf(GameInstallationStatus status) => switch (status) {
  CheckingInstallation() => 'none',
  InstallationUnavailable() => 'retry',
  Installed() => 'play',
  ReadyToInstall() => 'install',
  Installing(:final progress) => progress.stage == InstallStage.downloading ? 'cancel' : 'busy',
};

/// Linha curta abaixo do botão que diz a situação do jogo neste computador.
class _InstallationCaption extends StatelessWidget {
  const _InstallationCaption(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.small.withColor(AppColors.subtitle);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        if (icon != null) Icon(icon, size: 16, color: AppColors.cta),
        Flexible(
          child: Text(text, textAlign: TextAlign.center, style: style),
        ),
      ],
    );
  }
}

/// Ações de um jogo da biblioteca conforme a instalação neste computador:
/// "Instalar" (roxo) enquanto o jogo não está no computador e "Jogar" (verde)
/// depois de instalado, como nas lojas de jogos.
class _LibraryGameActions extends StatefulWidget {
  const _LibraryGameActions({
    required this.gameTitle,
    required this.status,
    required this.onPlay,
    required this.onInstall,
    required this.onCancelInstallation,
    required this.onUninstall,
    required this.onRetry,
  });

  final String gameTitle;
  final GameInstallationStatus status;
  final VoidCallback onPlay;
  final VoidCallback onInstall;
  final VoidCallback onCancelInstallation;
  final VoidCallback onUninstall;

  /// Busca os instaladores de novo, quando a API não respondeu.
  final VoidCallback onRetry;

  @override
  State<_LibraryGameActions> createState() => _LibraryGameActionsState();
}

class _LibraryGameActionsState extends State<_LibraryGameActions> {
  // Um só nó para o controle principal: só existe um de cada vez.
  final FocusNode _mainControlFocusNode = FocusNode(debugLabel: 'library-game-main-control');
  bool _containsFocus = false;
  bool _isFocusPending = false;

  @override
  void didUpdateWidget(covariant _LibraryGameActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sem isto, o botão em foco some e o teclado volta ao início da tela.
    if (_mainControlOf(oldWidget.status) != _mainControlOf(widget.status) && (_containsFocus || _isFocusPending)) {
      _isFocusPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _moveFocusToMainControl());
    }
  }

  void _moveFocusToMainControl() {
    if (!mounted || !_isFocusPending) {
      return;
    }
    // Se a pessoa já foi para outro controle, o foco fica onde ela está.
    final focusedNode = FocusManager.instance.primaryFocus;
    if (focusedNode != null && focusedNode is! FocusScopeNode && !_containsFocus) {
      _isFocusPending = false;
      return;
    }
    // Enquanto confere e extrai não há controle: o foco espera pelo "Jogar".
    if (_mainControlFocusNode.context != null) {
      _mainControlFocusNode.requestFocus();
      _isFocusPending = false;
    }
  }

  @override
  void dispose() {
    _mainControlFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.gameTitle;
    final content = switch (widget.status) {
      // Mesma altura de um botão, para o card não pular quando a API responder.
      CheckingInstallation() => const SizedBox(
        height: AppSizes.minTarget,
        child: Center(child: _InstallationCaption('Verificando a instalação...')),
      ),
      InstallationUnavailable(:final isLoadFailure) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          CanButton(
            label: 'Tentar de novo',
            semanticLabel: 'Buscar o instalador de $title de novo',
            style: CanButtonStyle.secondary,
            horizontalPadding: 16,
            leadingIcon: LucideIcons.refreshCw,
            focusNode: _mainControlFocusNode,
            onPressed: widget.onRetry,
          ),
          _InstallationCaption(
            isLoadFailure ? 'Não foi possível buscar o instalador.' : 'Instalador indisponível no momento.',
          ),
        ],
      ),
      Installed() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: CanButton(
                  label: 'Jogar',
                  semanticLabel: 'Jogar ${widget.gameTitle}',
                  style: CanButtonStyle.cta,
                  horizontalPadding: 16,
                  leading: const FilledPlayIcon(color: AppColors.onAccent),
                  focusNode: _mainControlFocusNode,
                  onPressed: widget.onPlay,
                ),
              ),
              CanIconButton(
                icon: LucideIcons.trash2,
                iconSize: 20,
                semanticLabel: 'Desinstalar $title',
                tooltip: 'Desinstalar',
                onPressed: widget.onUninstall,
              ),
            ],
          ),
          const _InstallationCaption('Instalado neste computador', icon: LucideIcons.circleCheck),
        ],
      ),
      ReadyToInstall(:final gamePackage, :final failureMessage) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          CanButton(
            label: 'Instalar',
            semanticLabel: 'Instalar $title, ${formatFileSize(gamePackage.sizeInBytes)}',
            style: CanButtonStyle.primary,
            horizontalPadding: 16,
            leadingIcon: LucideIcons.download,
            focusNode: _mainControlFocusNode,
            onPressed: widget.onInstall,
          ),
          // O tamanho já está no nome do botão para o leitor de tela.
          ExcludeSemantics(child: _InstallationCaption('Não instalado · ${formatFileSize(gamePackage.sizeInBytes)}')),
          if (failureMessage != null) FieldErrorText(failureMessage),
        ],
      ),
      Installing(:final progress) => _InstallProgressView(
        gameTitle: title,
        progress: progress,
        cancelFocusNode: _mainControlFocusNode,
        onCancel: widget.onCancelInstallation,
      ),
    };
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (hasFocus) => _containsFocus = hasFocus,
      child: content,
    );
  }
}

/// Barra de progresso da instalação, com o "Cancelar" enquanto baixa.
class _InstallProgressView extends StatelessWidget {
  const _InstallProgressView({
    required this.gameTitle,
    required this.progress,
    required this.cancelFocusNode,
    required this.onCancel,
  });

  final String gameTitle;
  final InstallProgress progress;
  final FocusNode cancelFocusNode;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final fraction = progress.fraction;
    final description = switch (progress.stage) {
      InstallStage.downloading => fraction == null ? 'Baixando...' : 'Baixando ${(fraction * 100).floor()}%',
      InstallStage.verifying => 'Conferindo o download...',
      InstallStage.extracting => 'Instalando...',
    };
    // Sem percentual, a barra fica em movimento. Quem pede menos movimento no
    // Windows vê só o texto.
    final showsBar = fraction != null || !MediaQuery.disableAnimationsOf(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          // Um nó só para o leitor de tela: "Instalação de Mindustry, Baixando 45%".
          child: Semantics(
            container: true,
            label: 'Instalação de $gameTitle',
            value: description,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Text(description, style: AppTextStyles.small.emphasized),
                  if (showsBar)
                    ClipRRect(
                      borderRadius: AppRadii.fullAll,
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 8,
                        backgroundColor: AppColors.border,
                        color: AppColors.primaryFocus,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (progress.stage == InstallStage.downloading)
          CanIconButton(
            icon: LucideIcons.x,
            iconSize: 20,
            semanticLabel: 'Cancelar a instalação de $gameTitle',
            tooltip: 'Cancelar',
            focusNode: cancelFocusNode,
            onPressed: onCancel,
          ),
      ],
    );
  }
}

/// Confirmação antes de apagar os arquivos do jogo, com o foco em "Cancelar".
class _UninstallDialog extends StatelessWidget {
  const _UninstallDialog({required this.gameTitle});

  final String gameTitle;

  @override
  Widget build(BuildContext context) {
    final title = 'Desinstalar $gameTitle?';
    return Dialog(
      backgroundColor: AppColors.panel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Semantics(
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: AppTextStyles.xLarge),
                const SizedBox(height: 8),
                Text(
                  'Os arquivos do jogo serão apagados deste computador. O jogo continua na sua biblioteca, '
                  'e você pode instalar de novo quando quiser.',
                  style: AppTextStyles.medium,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 12,
                  children: [
                    CanButton(
                      label: 'Cancelar',
                      style: CanButtonStyle.secondary,
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    CanButton(
                      label: 'Desinstalar',
                      style: CanButtonStyle.destructive,
                      leadingIcon: LucideIcons.trash2,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
