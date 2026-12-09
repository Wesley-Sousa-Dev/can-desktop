import 'package:flutter/widgets.dart';

/// Pontos de quebra do site (sm 640, md 768, lg 1024). A janela da Can tem no
/// mínimo 800 px de largura, então o layout de celular nunca aparece: só
/// muda o que o site muda a partir de lg, como as colunas da página do jogo.
extension Breakpoints on BuildContext {
  double get _windowWidth => MediaQuery.sizeOf(this).width;

  bool get isLargeWindow => _windowWidth >= 1024;
}
