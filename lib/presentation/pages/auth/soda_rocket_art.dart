import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../theme/app_colors.dart';

// Ilustração das telas de entrar e criar conta: latas de refrigerante
// chacoalhadas viram foguetes, empurradas pelo jato que espirra da abertura.
// É decorativa e usa só as cores do manual. É o mesmo desenho do site (um
// SVG de 600 × 800), pintado com o Canvas, e para de se mexer para quem pediu
// menos movimento nas configurações do sistema (WCAG 2.3.3).

const double _viewBoxWidth = 600;
const double _viewBoxHeight = 800;

enum _SodaFlavor { grape, blueberry, lime }

class _FlavorColors {
  const _FlavorColors({required this.bodyShadow, required this.bodyLight, required this.soda, required this.emblem});

  final Color bodyShadow;
  final Color bodyLight;
  final Color soda;
  final Color emblem;
}

const Map<_SodaFlavor, _FlavorColors> _flavorColors = {
  _SodaFlavor.grape: _FlavorColors(
    bodyShadow: AppColors.primaryHover,
    bodyLight: AppColors.primary,
    soda: AppColors.primaryFocus,
    emblem: AppColors.primary,
  ),
  _SodaFlavor.blueberry: _FlavorColors(
    bodyShadow: AppColors.card,
    bodyLight: AppColors.tag,
    soda: AppColors.tag,
    emblem: AppColors.tag,
  ),
  _SodaFlavor.lime: _FlavorColors(
    bodyShadow: AppColors.background,
    bodyLight: AppColors.cta,
    soda: AppColors.cta,
    emblem: AppColors.cta,
  ),
};

// A lata é desenhada em pé, centrada na origem: tampa em y = -60 e fundo em y = 60.
// O jato sai pela abertura da tampa, para cima, e a rotação de cada lata o
// aponta para trás, como o rastro de um cometa.
final Path _sodaStreamPath = parseSvgPathData(
  'M -4 -64 C -16 -92 -6 -118 -22 -150 C -38 -182 -24 -210 -46 -244 C -60 -266 -34 -292 -8 -286 '
  'C 14 -300 46 -284 52 -258 C 58 -228 36 -206 36 -174 C 36 -140 18 -112 16 -64 Z',
);
final Path _sodaHighlightPath = parseSvgPathData(
  'M 2 -66 C -4 -100 4 -130 -6 -170 C -12 -200 -4 -226 -14 -252 C -2 -258 8 -250 10 -238 '
  'C 12 -214 6 -196 12 -168 C 18 -134 10 -100 8 -66 Z',
);
final Path _labelWavePath = parseSvgPathData('M -35 -10 C -15 -22 15 2 35 -10 L 35 22 C 15 34 -15 10 -35 22 Z');
final Path _emblemArcPath = parseSvgPathData('M 4.5 1.5 A 6 6 0 1 0 4.5 10.5');

typedef _Circle = ({double x, double y, double radius});

// Espuma que estoura pela abertura, como quando se abre uma lata chacoalhada.
const List<_Circle> _foamBurst = [
  (x: -6, y: -72, radius: 11),
  (x: 8, y: -80, radius: 13),
  (x: 22, y: -70, radius: 9),
  (x: -16, y: -86, radius: 8),
  (x: 20, y: -92, radius: 9),
  (x: 4, y: -98, radius: 10),
  (x: -8, y: -106, radius: 7),
  (x: 14, y: -112, radius: 6),
];

// Bolhinhas de gás dentro do jato.
const List<_Circle> _fizzBubbles = [
  (x: -10, y: -140, radius: 4),
  (x: 14, y: -168, radius: 5),
  (x: -24, y: -208, radius: 6),
  (x: 22, y: -228, radius: 4),
  (x: 2, y: -196, radius: 3),
  (x: -30, y: -250, radius: 5),
  (x: 32, y: -256, radius: 6),
];

// O fim do jato se quebra em gotas.
const List<_Circle> _streamEndDrops = [
  (x: -52, y: -284, radius: 6),
  (x: -22, y: -304, radius: 5),
  (x: 30, y: -306, radius: 7),
  (x: 58, y: -282, radius: 4),
  (x: 2, y: -322, radius: 4),
];

typedef _SprayDroplet = ({double startX, double travelX, double travelY, double radius, double delaySeconds});

const List<_SprayDroplet> _sprayDroplets = [
  (startX: 4, travelX: -30, travelY: -230, radius: 5, delaySeconds: 0),
  (startX: 8, travelX: 30, travelY: -250, radius: 4, delaySeconds: 0.2),
  (startX: 6, travelX: -70, travelY: -140, radius: 4, delaySeconds: 0.4),
  (startX: 6, travelX: 72, travelY: -150, radius: 3.5, delaySeconds: 0.6),
  (startX: 4, travelX: -12, travelY: -290, radius: 6, delaySeconds: 0.8),
  (startX: 8, travelX: 44, travelY: -200, radius: 3, delaySeconds: 1),
  (startX: 6, travelX: -50, travelY: -260, radius: 4.5, delaySeconds: 1.2),
  (startX: 6, travelX: 16, travelY: -180, radius: 3, delaySeconds: 1.4),
];

class _FlyingCan {
  const _FlyingCan({
    required this.flavor,
    required this.x,
    required this.y,
    required this.angle,
    required this.scale,
    required this.animationDelaySeconds,
    this.isTumbling = false,
  });

  final _SodaFlavor flavor;
  final double x;
  final double y;
  final double angle;
  final double scale;
  final double animationDelaySeconds;

  /// A lata gira no próprio eixo, desgovernada, em vez de só balançar.
  final bool isTumbling;
}

// Voam para cima e para a direita, em formação, com o rastro para trás.
const List<_FlyingCan> _flyingCans = [
  _FlyingCan(flavor: _SodaFlavor.grape, x: 390, y: 300, angle: 220, scale: 1.4, animationDelaySeconds: 0),
  _FlyingCan(flavor: _SodaFlavor.blueberry, x: 170, y: 170, angle: 212, scale: 0.9, animationDelaySeconds: 0.8),
  _FlyingCan(flavor: _SodaFlavor.lime, x: 505, y: 580, angle: 228, scale: 0.8, animationDelaySeconds: 1.6),
  _FlyingCan(
    flavor: _SodaFlavor.grape,
    x: 520,
    y: 110,
    angle: 225,
    scale: 0.45,
    animationDelaySeconds: 0,
    isTumbling: true,
  ),
];

/// Centro aproximado do desenho de uma lata (com o jato), eixo das animações.
const Offset _canCenter = Offset(0, -126);

// Gerador pseudoaleatório com semente fixa, o mesmo do site: as estrelas e as
// bolhas ficam nos mesmos lugares.
double Function() _createSeededRandom(int seed) {
  var state = seed;
  return () {
    state = (state * 16807) % 2147483647;
    return state / 2147483647;
  };
}

double _roundToTenth(double value) => (value * 10).round() / 10;

typedef _Star = ({double x, double y, double radius, double delaySeconds, bool twinkles});
typedef _RisingBubble = ({double x, double y, double radius, double delaySeconds});

const double _skyExtraHeight = 900;
const double _skyExtraWidth = 300;

final List<_Star> _stars = () {
  final random = _createSeededRandom(42);
  return [
    for (var starIndex = 0; starIndex < 110; starIndex++)
      (
        x: _roundToTenth(-_skyExtraWidth + random() * (_viewBoxWidth + _skyExtraWidth * 2)),
        y: _roundToTenth(random() * (_viewBoxHeight + _skyExtraHeight)),
        radius: _roundToTenth(0.8 + random() * 1.8),
        delaySeconds: _roundToTenth(random() * 3),
        twinkles: starIndex % 3 == 0,
      ),
  ];
}();

final List<_RisingBubble> _risingBubbles = () {
  final random = _createSeededRandom(7);
  return [
    for (var bubbleIndex = 0; bubbleIndex < 20; bubbleIndex++)
      (
        x: _roundToTenth(random() * _viewBoxWidth),
        y: _roundToTenth(620 + random() * (_viewBoxHeight + _skyExtraHeight - 700)),
        radius: _roundToTenth(3 + random() * 6),
        delaySeconds: _roundToTenth(random() * 7),
      ),
  ];
}();

/// Como a arte ocupa a área.
enum SodaRocketFit {
  /// Preenche a área cortando as bordas (faixa curta acima do formulário).
  cover,

  /// Mostra o desenho inteiro no topo e estende o céu pelo resto (coluna alta).
  contain,
}

class SodaRocketArt extends StatefulWidget {
  const SodaRocketArt({super.key, required this.fit});

  final SodaRocketFit fit;

  @override
  State<SodaRocketArt> createState() => _SodaRocketArtState();
}

class _SodaRocketArtState extends State<SodaRocketArt> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) => _elapsedSeconds.value = elapsed.inMicroseconds / 1e6);
  final ValueNotifier<double> _elapsedSeconds = ValueNotifier(0);
  bool _isAnimated = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isAnimated = !MediaQuery.disableAnimationsOf(context);
    if (_isAnimated && !_ticker.isActive) {
      _ticker.start();
    } else if (!_isAnimated && _ticker.isActive) {
      _ticker.stop();
      _elapsedSeconds.value = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsedSeconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SodaRocketPainter(elapsedSeconds: _elapsedSeconds, fit: widget.fit, isAnimated: _isAnimated),
        ),
      ),
    );
  }
}

/// Fase de 0 a 1 de uma animação infinita que começou depois de [delaySeconds].
double _phase(double elapsedSeconds, double durationSeconds, double delaySeconds) {
  final progress = ((elapsedSeconds - delaySeconds) % durationSeconds) / durationSeconds;
  return progress < 0 ? progress + 1 : progress;
}

/// Vai e volta (0 → 1 → 0) com ease-in-out, como os keyframes 0%, 50% e 100% do site.
double _pingPong(double phase) {
  final halfProgress = phase < 0.5 ? phase / 0.5 : (1 - phase) / 0.5;
  return Curves.easeInOut.transform(halfProgress);
}

class _SodaRocketPainter extends CustomPainter {
  _SodaRocketPainter({required this.elapsedSeconds, required this.fit, required this.isAnimated})
    : super(repaint: elapsedSeconds);

  final ValueNotifier<double> elapsedSeconds;
  final SodaRocketFit fit;
  final bool isAnimated;

  double get _time => elapsedSeconds.value;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = fit == SodaRocketFit.cover
        ? math.max(size.width / _viewBoxWidth, size.height / _viewBoxHeight)
        : math.min(size.width / _viewBoxWidth, size.height / _viewBoxHeight);
    final horizontalOffset = (size.width - _viewBoxWidth * scale) / 2;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(horizontalOffset, 0);
    canvas.scale(scale);

    // A área visível, nas coordenadas do desenho: o céu precisa cobri-la toda.
    final visibleArea = Rect.fromLTRB(
      -horizontalOffset / scale,
      0,
      (size.width - horizontalOffset) / scale,
      size.height / scale,
    );
    _paintSky(canvas, visibleArea);
    _paintStars(canvas);
    _paintPlanetAndBubble(canvas);
    for (final flyingCan in _flyingCans) {
      _paintFlyingCan(canvas, flyingCan);
    }
    _paintRisingBubbles(canvas);
    canvas.restore();
  }

  void _paintSky(Canvas canvas, Rect visibleArea) {
    // Abaixo do desenho, o céu continua na cor da base.
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.primaryHover, AppColors.panel, AppColors.backgroundBase],
        stops: [0, 0.5, 1],
      ).createShader(const Rect.fromLTWH(0, 0, _viewBoxWidth, _viewBoxHeight));
    canvas.drawRect(visibleArea.inflate(4), skyPaint);

    const glowCenter = Offset(380, 320);
    canvas.drawCircle(
      glowCenter,
      320,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.tag.withValues(alpha: 0.28), AppColors.tag.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: 320)),
    );
  }

  void _paintStars(Canvas canvas) {
    final starPaint = Paint()..color = AppColors.title;
    for (final star in _stars) {
      final double opacity;
      if (!star.twinkles) {
        opacity = 0.6;
      } else if (!isAnimated) {
        opacity = 1;
      } else {
        opacity = 0.25 + 0.75 * _pingPong(_phase(_time, 3, star.delaySeconds));
      }
      canvas.drawCircle(
        Offset(star.x, star.y),
        star.radius,
        starPaint..color = AppColors.title.withValues(alpha: opacity),
      );
    }

    void paintShootingStar(Offset start, Offset end, double strokeWidth) {
      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(start, end, [
            AppColors.title.withValues(alpha: 0.9),
            AppColors.title.withValues(alpha: 0),
          ]),
      );
    }

    paintShootingStar(const Offset(455, 135), const Offset(575, 40), 2.5);
    paintShootingStar(const Offset(40, 430), const Offset(120, 368), 2);
  }

  void _paintPlanetAndBubble(Canvas canvas) {
    // Planeta com anel no canto e uma bolha gigante de refrigerante.
    canvas.drawCircle(
      const Offset(40, 60),
      150,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(100, 120),
          225,
          [AppColors.tag, AppColors.primaryHover, AppColors.backgroundBase],
          [0, 0.65, 1],
        ),
    );
    _paintRotatedEllipse(
      canvas,
      center: const Offset(40, 60),
      radiusX: 250,
      radiusY: 46,
      degrees: -18,
      paint: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.primaryFocus.withValues(alpha: 0.5),
    );

    const bubbleCenter = Offset(500, 420);
    canvas.drawCircle(
      bubbleCenter,
      50,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(485, 400), 70, [
          AppColors.primaryFocus.withValues(alpha: 0.45),
          AppColors.primaryFocus.withValues(alpha: 0.05),
        ]),
    );
    canvas.drawCircle(
      bubbleCenter,
      50,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.title.withValues(alpha: 0.35),
    );
    _paintRotatedEllipse(
      canvas,
      center: const Offset(482, 398),
      radiusX: 13,
      radiusY: 7,
      degrees: -30,
      paint: Paint()..color = AppColors.title.withValues(alpha: 0.5),
    );
  }

  void _paintRotatedEllipse(
    Canvas canvas, {
    required Offset center,
    required double radiusX,
    required double radiusY,
    required double degrees,
    required Paint paint,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: radiusX * 2, height: radiusY * 2), paint);
    canvas.restore();
  }

  void _paintFlyingCan(Canvas canvas, _FlyingCan flyingCan) {
    final colors = _flavorColors[flyingCan.flavor]!;
    canvas.save();
    canvas.translate(flyingCan.x, flyingCan.y);
    canvas.rotate(flyingCan.angle * math.pi / 180);
    canvas.scale(flyingCan.scale);

    // A animação gira e desloca a lata em torno do próprio centro.
    if (isAnimated) {
      canvas.translate(_canCenter.dx, _canCenter.dy);
      if (flyingCan.isTumbling) {
        canvas.rotate(2 * math.pi * _phase(_time, 14, flyingCan.animationDelaySeconds));
      } else {
        final bob = _pingPong(_phase(_time, 4, flyingCan.animationDelaySeconds));
        canvas.translate(0, -12 * bob);
        canvas.rotate(4 * bob * math.pi / 180);
      }
      canvas.translate(-_canCenter.dx, -_canCenter.dy);
    }

    _paintSodaStream(canvas, colors, flyingCan.animationDelaySeconds);
    _paintCanBody(canvas, colors);
    final foamPaint = Paint()..color = AppColors.title.withValues(alpha: 0.92);
    // A espuma vem por último para ficar por cima da tampa, saindo da lata.
    for (final foam in _foamBurst) {
      canvas.drawCircle(Offset(foam.x, foam.y), foam.radius, foamPaint);
    }
    canvas.restore();
  }

  void _paintSodaStream(Canvas canvas, _FlavorColors colors, double canDelaySeconds) {
    canvas.drawPath(
      _sodaStreamPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -64),
          const Offset(0, -300),
          [colors.soda, colors.soda.withValues(alpha: 0.75), colors.soda.withValues(alpha: 0.15)],
          [0, 0.6, 1],
        ),
    );
    canvas.drawPath(_sodaHighlightPath, Paint()..color = AppColors.title.withValues(alpha: 0.3));

    final fizzPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.title.withValues(alpha: 0.75);
    for (final bubble in _fizzBubbles) {
      canvas.drawCircle(Offset(bubble.x, bubble.y), bubble.radius, fizzPaint);
    }
    final dropPaint = Paint()..color = colors.soda.withValues(alpha: 0.6);
    for (final drop in _streamEndDrops) {
      canvas.drawCircle(Offset(drop.x, drop.y), drop.radius, dropPaint);
    }

    final speedLinePaint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.title.withValues(alpha: 0.25);
    canvas.drawLine(const Offset(-30, -96), const Offset(-52, -236), speedLinePaint);
    canvas.drawLine(const Offset(40, -104), const Offset(60, -220), speedLinePaint);

    for (final droplet in _sprayDroplets) {
      var travel = 0.0;
      var scale = 1.0;
      var opacity = 1.0;
      if (isAnimated) {
        final phase = _phase(_time, 1.6, canDelaySeconds + droplet.delaySeconds);
        travel = Curves.easeOut.transform(phase);
        scale = 1 - 0.7 * travel;
        opacity = phase < 0.12
            ? Curves.easeOut.transform(phase / 0.12)
            : 1 - Curves.easeOut.transform((phase - 0.12) / 0.88);
      }
      canvas.drawCircle(
        Offset(droplet.startX + droplet.travelX * travel, -80 + droplet.travelY * travel),
        droplet.radius * scale,
        Paint()..color = colors.soda.withValues(alpha: opacity),
      );
    }
  }

  void _paintCanBody(Canvas canvas, _FlavorColors colors) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 60), width: 70, height: 18),
      Paint()..color = AppColors.disabled,
    );

    const bodyRect = Rect.fromLTWH(-35, -60, 70, 120);
    canvas.save();
    canvas.clipRect(bodyRect);
    canvas.drawRect(
      bodyRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-35, 0),
          const Offset(35, 0),
          [colors.bodyShadow, colors.bodyLight, colors.bodyLight, colors.bodyShadow],
          [0, 0.4, 0.65, 1],
        ),
    );
    canvas.drawPath(_labelWavePath, Paint()..color = AppColors.title.withValues(alpha: 0.92));
    final emblemPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.emblem
      ..strokeWidth = 3.5;
    canvas.drawCircle(const Offset(0, 6), 11, emblemPaint);
    canvas.drawPath(
      _emblemArcPath,
      emblemPaint
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-25, -56, 7, 112), const Radius.circular(3.5)),
      Paint()..color = AppColors.title.withValues(alpha: 0.25),
    );
    canvas.restore();

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -60), width: 70, height: 18),
      Paint()..color = AppColors.placeholder,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -60), width: 56, height: 12),
      Paint()..color = AppColors.disabled,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(9, -61), width: 18, height: 7),
      Paint()..color = AppColors.backgroundBase,
    );

    // Anel da lata, aberto e inclinado.
    canvas.save();
    canvas.translate(-8, -63);
    canvas.rotate(-18 * math.pi / 180);
    canvas.translate(8, 63);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -67, 20, 7), const Radius.circular(3.5)),
      Paint()..color = AppColors.title.withValues(alpha: 0.9),
    );
    canvas.restore();
  }

  void _paintRisingBubbles(Canvas canvas) {
    final bubblePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final bubble in _risingBubbles) {
      var rise = 0.0;
      var opacity = 0.6;
      if (isAnimated) {
        final phase = _phase(_time, 7, bubble.delaySeconds);
        rise = -220 * phase;
        opacity = phase < 0.15 ? 0.8 * (phase / 0.15) : 0.8 * (1 - (phase - 0.15) / 0.85);
      }
      canvas.drawCircle(
        Offset(bubble.x, bubble.y + rise),
        bubble.radius,
        bubblePaint..color = AppColors.title.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_SodaRocketPainter oldDelegate) => oldDelegate.fit != fit || oldDelegate.isAnimated != isAnimated;
}
