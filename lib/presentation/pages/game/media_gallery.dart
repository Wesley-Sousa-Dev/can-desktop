import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/pressable.dart';

/// Galeria de capturas de tela: a imagem grande, as miniaturas e uma janela
/// ampliada que se navega com as setas do teclado e fecha com o Esc.
class MediaGallery extends StatefulWidget {
  const MediaGallery({super.key, required this.gameTitle, required this.screenshotUrls});

  final String gameTitle;
  final List<String> screenshotUrls;

  @override
  State<MediaGallery> createState() => _MediaGalleryState();
}

class _MediaGalleryState extends State<MediaGallery> {
  late final ValueNotifier<int> _selectedIndex = ValueNotifier(0);

  int get _totalScreenshots => widget.screenshotUrls.length;

  String _describeScreenshot(int screenshotIndex) {
    return 'Captura de tela ${screenshotIndex + 1} de $_totalScreenshots de ${widget.gameTitle}';
  }

  void _showPreviousScreenshot() {
    _selectedIndex.value = (_selectedIndex.value - 1 + _totalScreenshots) % _totalScreenshots;
  }

  void _showNextScreenshot() {
    _selectedIndex.value = (_selectedIndex.value + 1) % _totalScreenshots;
  }

  // O diálogo deixa o resto da tela inerte, prende o foco na janela e fecha
  // com Esc. Ao fechar, o foco volta ao botão "Ampliar".
  Future<void> _openLightbox() {
    return showDialog<void>(
      context: context,
      barrierColor: AppColors.backgroundBase,
      barrierLabel: 'Fechar',
      builder: (dialogContext) => _Lightbox(
        selectedIndex: _selectedIndex,
        screenshotUrls: widget.screenshotUrls,
        describeScreenshot: _describeScreenshot,
        onPrevious: _showPreviousScreenshot,
        onNext: _showNextScreenshot,
      ),
    );
  }

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.screenshotUrls.isEmpty) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<int>(
      valueListenable: _selectedIndex,
      builder: (context, selectedIndex, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Pressable(
            onPressed: _openLightbox,
            borderRadius: AppRadii.largeAll,
            semanticLabel: 'Ampliar: ${_describeScreenshot(selectedIndex)}',
            excludeChildSemantics: true,
            builder: (context, state) => Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: AppColors.panel,
                borderRadius: AppRadii.largeAll,
                boxShadow: AppShadows.strong,
              ),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: NetworkScreenshot(imageUrl: widget.screenshotUrls[selectedIndex], decodeWidth: 1600),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: const BoxDecoration(
                        color: AppColors.backgroundBase,
                        borderRadius: AppRadii.mediumAll,
                        boxShadow: AppShadows.medium,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          const Icon(LucideIcons.expand, size: 16, color: AppColors.title),
                          Text(
                            'Ampliar',
                            style: AppTextStyles.small.emphasized.copyWith(
                              decoration: state.isHovered ? TextDecoration.underline : TextDecoration.none,
                              decorationColor: AppColors.title,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              CanIconButton(
                icon: LucideIcons.chevronLeft,
                semanticLabel: 'Captura de tela anterior',
                onPressed: _showPreviousScreenshot,
              ),
              Expanded(
                child: LayoutFocusOrder(
                  // As miniaturas vêm antes do botão "próxima" na ordem do Tab.
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const columns = 4;
                      const gap = 8.0;
                      final thumbnailWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final (index, screenshotUrl) in widget.screenshotUrls.indexed)
                            SizedBox(
                              width: thumbnailWidth,
                              child: Pressable(
                                onPressed: () => _selectedIndex.value = index,
                                isSelected: index == selectedIndex,
                                semanticLabel: 'Mostrar captura de tela ${index + 1} de $_totalScreenshots',
                                builder: (context, state) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    borderRadius: AppRadii.mediumAll,
                                    border: Border.all(
                                      width: 2,
                                      color: index == selectedIndex
                                          ? AppColors.primaryFocus
                                          : (state.isHovered ? AppColors.borderInput : Colors.transparent),
                                    ),
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: NetworkScreenshot(imageUrl: screenshotUrl, decodeWidth: 320),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              CanIconButton(
                icon: LucideIcons.chevronRight,
                semanticLabel: 'Próxima captura de tela',
                onPressed: _showNextScreenshot,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Lightbox extends StatelessWidget {
  const _Lightbox({
    required this.selectedIndex,
    required this.screenshotUrls,
    required this.describeScreenshot,
    required this.onPrevious,
    required this.onNext,
  });

  final ValueListenable<int> selectedIndex;
  final List<String> screenshotUrls;
  final String Function(int index) describeScreenshot;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      onPrevious();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      onNext();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1024),
            child: Material(
              color: AppColors.panel,
              clipBehavior: Clip.antiAlias,
              shape: const RoundedRectangleBorder(borderRadius: AppRadii.largeAll),
              child: ValueListenableBuilder<int>(
                valueListenable: selectedIndex,
                builder: (context, index, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(describeScreenshot(index), style: AppTextStyles.medium.emphasized),
                            ),
                          ),
                          CanIconButton(
                            icon: LucideIcons.x,
                            semanticLabel: 'Fechar',
                            hasBorder: false,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Semantics(
                          image: true,
                          label: describeScreenshot(index),
                          child: NetworkScreenshot(imageUrl: screenshotUrls[index], fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          CanButton(
                            label: 'Anterior',
                            style: const CanButtonStyle(hoverBackground: AppColors.card, foreground: AppColors.title),
                            textStyle: AppTextStyles.medium,
                            horizontalPadding: 12,
                            leadingIcon: LucideIcons.chevronLeft,
                            onPressed: onPrevious,
                          ),
                          Text(
                            'Use as setas do teclado para navegar',
                            style: AppTextStyles.small.withColor(AppColors.subtitle),
                          ),
                          CanButton(
                            label: 'Próxima',
                            style: const CanButtonStyle(hoverBackground: AppColors.card, foreground: AppColors.title),
                            textStyle: AppTextStyles.medium,
                            horizontalPadding: 12,
                            trailingIcon: LucideIcons.chevronRight,
                            onPressed: onNext,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
