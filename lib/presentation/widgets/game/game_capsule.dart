import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/date_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/rules/release_and_reviews.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../ui/badges.dart';
import '../ui/pressable.dart';
import 'game_cover.dart';
import 'price_tag.dart';
import 'review_summary_text.dart';

/// Quanto da grade a cápsula ocupa: metade, um terço ou um quarto.
enum GameCapsuleSize { large, medium, small }

// Um pequeno atraso evita que a cápsula cresça quando o mouse só passa por cima.
const Duration _expandDelay = Duration(milliseconds: 300);
const Duration _collapseDelay = Duration(milliseconds: 150);
const Duration _transitionDuration = Duration(milliseconds: 200);
const int _tagsShown = 4;

/// Quanto a versão ampliada passa da borda da cápsula, de cada lado e em cima.
const double _expansionOverflow = 24;

// Frase com o que a versão ampliada mostra, para o leitor de tela ouvir as
// mesmas informações sem precisar do mouse.
String _describeExpandedContent(GameShowcase game) {
  final sentences = <String>[
    if (game.genres.isNotEmpty) 'Gêneros: ${formatConjunctionList(game.genres.map((genre) => genre.name).toList())}.',
    if (game.tags.isNotEmpty) 'Categorias: ${formatConjunctionList(game.tags.take(_tagsShown).toList())}.',
    if (game.reviewSummary case final reviewSummary?)
      'Análises: ${getReviewLabel(reviewSummary)}, ${formatCount(reviewSummary.totalReviews)}.',
    if (game.releaseDate case final releaseDate?) 'Lançamento: ${formatShortDate(releaseDate)}.',
  ];
  return sentences.join(' ');
}

/// Cápsula de jogo como a da Steam: capa, nome e preço. Com o mouse em cima
/// ou o foco do teclado, ela cresce no lugar e mostra uma captura de tela, os
/// gêneros, as categorias, as análises e a data de lançamento. Segue a WCAG 1.4.13: o mouse pode passear pela
/// versão ampliada, o Esc a fecha e ela só some quando o mouse ou o foco saem.
class GameCapsule extends StatefulWidget {
  const GameCapsule({super.key, required this.game, required this.size});

  final GameShowcase game;
  final GameCapsuleSize size;

  @override
  State<GameCapsule> createState() => _GameCapsuleState();
}

class _GameCapsuleState extends State<GameCapsule> {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  Timer? _timer;
  bool _isExpanded = false;
  bool _isHovered = false;
  bool _isFocusVisible = false;
  double _capsuleWidth = 0;

  void _openGame() => context.go(AppRoutes.game(widget.game.id));

  void _schedule(VoidCallback action, Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void _expand() {
    _timer?.cancel();
    // A versão ampliada só existe em janelas largas, como no site.
    if (!mounted || !context.isLargeWindow || _isExpanded) {
      return;
    }
    _capsuleWidth = context.size?.width ?? 0;
    _overlayController.show();
    HardwareKeyboard.instance.addHandler(_handleKey);
    setState(() => _isExpanded = true);
  }

  void _collapse() {
    _timer?.cancel();
    if (!mounted || !_isExpanded) {
      return;
    }
    HardwareKeyboard.instance.removeHandler(_handleKey);
    setState(() => _isExpanded = false);
    // Espera a animação de saída antes de tirar a versão ampliada da tela.
    _timer = Timer(_transitionDuration, () {
      if (mounted && !_isExpanded) {
        _overlayController.hide();
      }
    });
  }

  bool _handleKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      _collapse();
    }
    return false;
  }

  // A versão ampliada fica no Overlay, fora da área que rola. A roda do mouse
  // sobre ela continua rolando a página, como no site.
  void _forwardScroll(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      Scrollable.maybeOf(context)?.position.pointerScroll(event.scrollDelta.dy);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    HardwareKeyboard.instance.removeHandler(_handleKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final description = _describeExpandedContent(widget.game);
    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: _buildExpandedOverlay,
        child: MouseRegion(
          onEnter: (_) => _schedule(_expand, _expandDelay),
          onExit: (_) => _schedule(_collapse, _collapseDelay),
          child: Pressable(
            isLink: true,
            borderRadius: AppRadii.largeAll,
            semanticLabel: [widget.game.title, if (description.isNotEmpty) description].join('. '),
            onPressed: _openGame,
            onHoverChanged: (isHovered) => setState(() => _isHovered = isHovered),
            onFocusChanged: (isFocusVisible) {
              setState(() => _isFocusVisible = isFocusVisible);
              isFocusVisible ? _expand() : _collapse();
            },
            builder: (context, state) => _CapsuleBody(game: widget.game, size: widget.size, isHovered: state.isHovered),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedOverlay(BuildContext context) {
    final animationsEnabled = !MediaQuery.disableAnimationsOf(context);
    final transitionDuration = animationsEnabled ? _transitionDuration : Duration.zero;
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: const Offset(-_expansionOverflow, -_expansionOverflow),
        child: SizedBox(
          width: _capsuleWidth + _expansionOverflow * 2,
          child: IgnorePointer(
            ignoring: !_isExpanded,
            child: Listener(
              onPointerSignal: _forwardScroll,
              child: MouseRegion(
                onEnter: (_) => _timer?.cancel(),
                onExit: (_) => _schedule(_collapse, _collapseDelay),
                child: AnimatedOpacity(
                  opacity: _isExpanded ? 1 : 0,
                  duration: transitionDuration,
                  child: AnimatedScale(
                    scale: _isExpanded ? 1 : 0.95,
                    duration: transitionDuration,
                    child: ExcludeSemantics(
                      // O leitor de tela já recebe o mesmo conteúdo pela descrição da cápsula.
                      child: GestureDetector(
                        onTap: _openGame,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: FocusRing(
                            isVisible: _isFocusVisible,
                            borderRadius: AppRadii.largeAll,
                            child: _ExpandedCapsule(game: widget.game, isHovered: _isHovered),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleBody extends StatelessWidget {
  const _CapsuleBody({required this.game, required this.size, required this.isHovered});

  final GameShowcase game;
  final GameCapsuleSize size;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final titleStyle = (size == GameCapsuleSize.large ? AppTextStyles.large : AppTextStyles.medium).emphasized;
    // O nome do jogo já abre o rótulo da cápsula; lido aqui de novo, viria repetido.
    final title = ExcludeSemantics(child: Text(game.title, style: titleStyle));
    final price = PriceTag(game: game);

    // Em colunas estreitas, alguns nomes cabem ao lado do preço e outros não, e
    // a grade ficava desalinhada. Na cápsula pequena, o nome fica sempre em cima.
    final footer = size == GameCapsuleSize.small
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              title,
              Align(alignment: Alignment.centerRight, child: price),
            ],
          )
        : Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [title, price],
          );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: AppColors.backgroundBase,
        borderRadius: AppRadii.largeAll,
        boxShadow: isHovered ? AppShadows.strong : AppShadows.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: AppRadii.large),
            child: GameCover(imageUrl: game.coverImageUrl, isZoomed: isHovered),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: footer),
        ],
      ),
    );
  }
}

class _ExpandedCapsule extends StatelessWidget {
  const _ExpandedCapsule({required this.game, required this.isHovered});

  final GameShowcase game;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final screenshotUrl = game.screenshotUrls.isEmpty ? null : game.screenshotUrls.first;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.strong,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (screenshotUrl != null)
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: NetworkScreenshot(imageUrl: screenshotUrl, decodeWidth: 960),
                        ),
                      // Faixa do preço, com a capa sobreposta no canto, como na
                      // Steam. O preço fica nos 3/5 da direita para nunca passar por
                      // baixo da capa.
                      Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        color: AppColors.backgroundBase,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: constraints.maxWidth * 3 / 5,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: PriceTag(game: game),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    width: constraints.maxWidth * 2 / 5,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(topRight: AppRadii.medium),
                        boxShadow: AppShadows.strong,
                      ),
                      child: GameCover(imageUrl: game.coverImageUrl),
                    ),
                  ),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(game.title, style: AppTextStyles.large.emphasized),
                if (game.tags.isNotEmpty) TagList(tags: game.tags.take(_tagsShown).toList(), spacing: 4),
                if (game.genres.isNotEmpty)
                  Text(game.genreNames, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                if (game.reviewSummary != null) ReviewSummaryText(reviewSummary: game.reviewSummary!),
                if (game.releaseDate != null)
                  Text(
                    'Lançamento: ${formatShortDate(game.releaseDate!)}',
                    style: AppTextStyles.small.withColor(AppColors.subtitle),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
