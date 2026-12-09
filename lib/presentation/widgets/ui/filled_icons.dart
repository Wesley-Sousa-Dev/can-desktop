import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

// A fonte do Lucide só tem ícones de contorno. Os dois únicos ícones
// preenchidos do site (o coração de quem já está na lista de desejos e o play
// do botão "Jogar") são desenhados aqui com os mesmos caminhos do Lucide.

final Path _heartPath = parseSvgPathData(
  'M2 9.5a5.5 5.5 0 0 1 9.591-3.676.56.56 0 0 0 .818 0A5.5 5.5 0 0 1 22 9.5c0 2.29-1.5 4-3 5.5l-5.492 5.313a2 2 0 0 1-3 .019L5 15c-1.5-1.5-3-3.2-3-5.5',
);

final Path _playPath = parseSvgPathData(
  'M5 5a2 2 0 0 1 3.008-1.728l11.997 6.998a2 2 0 0 1 .003 3.458l-12 7A2 2 0 0 1 5 19z',
);

class FilledHeartIcon extends StatelessWidget {
  const FilledHeartIcon({super.key, required this.color, this.size = 20});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LucidePathPainter(_heartPath, color)),
    );
  }
}

class FilledPlayIcon extends StatelessWidget {
  const FilledPlayIcon({super.key, required this.color, this.size = 20});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LucidePathPainter(_playPath, color)),
    );
  }
}

/// Preenche e contorna o caminho na grade de 24 × 24 do Lucide, com traço 2.
class _LucidePathPainter extends CustomPainter {
  const _LucidePathPainter(this.path, this.color);

  final Path path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LucidePathPainter oldDelegate) => oldDelegate.color != color || oldDelegate.path != path;
}
