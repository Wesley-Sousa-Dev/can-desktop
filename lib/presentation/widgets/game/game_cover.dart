import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../theme/app_colors.dart';

enum CoverShape {
  /// A capa horizontal da Steam (460 × 215), mostrada inteira, com o logo.
  capsule(460 / 215),

  /// Uma captura de tela em 16:9, para áreas grandes como o carrossel.
  screenshot(16 / 9);

  const CoverShape(this.aspectRatio);

  final double aspectRatio;
}

/// Imagem de um jogo, ou o ícone de um controle quando a loja não tem imagem.
/// As imagens ficam em cache no disco: abrir o app de novo não baixa tudo outra vez.
class GameCover extends StatelessWidget {
  const GameCover({
    super.key,
    required this.imageUrl,
    this.shape = CoverShape.capsule,
    this.isZoomed = false,
    this.decodeWidth,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final CoverShape shape;

  /// A capa cresce 5% quando o cartão em volta recebe o mouse.
  final bool isZoomed;

  /// Largura (em pixels físicos) para decodificar a imagem. As capturas da
  /// Steam têm 1920 px; decodificar só o necessário economiza memória.
  final int? decodeWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final animationsEnabled = !MediaQuery.disableAnimationsOf(context);
    // Decorativa, como o alt="" do site: o nome do jogo sempre aparece em
    // texto ao lado. Sem isto, o Narrador anunciava o card como uma imagem.
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: shape.aspectRatio,
        child: ClipRect(
          child: ColoredBox(
            color: AppColors.panel,
            child: url == null || url.isEmpty
                ? const _MissingCover()
                : AnimatedScale(
                    scale: isZoomed && animationsEnabled ? 1.05 : 1,
                    duration: const Duration(milliseconds: 300),
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: fit,
                      width: double.infinity,
                      height: double.infinity,
                      memCacheWidth: decodeWidth,
                      fadeInDuration: const Duration(milliseconds: 150),
                      placeholder: (context, url) => const SizedBox.expand(),
                      errorWidget: (context, url, error) => const _MissingCover(),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Imagem de rede que preenche a área, para galerias e fundos.
class NetworkScreenshot extends StatelessWidget {
  const NetworkScreenshot({super.key, required this.imageUrl, this.fit = BoxFit.cover, this.decodeWidth});

  final String imageUrl;
  final BoxFit fit;
  final int? decodeWidth;

  // Decorativa: quem dá nome à captura é o botão ou o título ao redor dela,
  // como "Ampliar: Captura de tela 1 de 5 de LIMBO".
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: decodeWidth,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (context, url) => const ColoredBox(color: AppColors.panel),
        errorWidget: (context, url, error) => const ColoredBox(color: AppColors.panel, child: _MissingCover()),
      ),
    );
  }
}

class _MissingCover extends StatelessWidget {
  const _MissingCover();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: FractionallySizedBox(
        widthFactor: 0.25,
        heightFactor: 0.5,
        child: FittedBox(child: Icon(LucideIcons.gamepad2, color: AppColors.borderInput)),
      ),
    );
  }
}
