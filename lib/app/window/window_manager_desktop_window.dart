import 'dart:math' as math;
import 'dart:ui' show Display;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/config/app_config.dart';
import '../../presentation/platform/desktop_window.dart';
import '../../presentation/theme/app_colors.dart';

/// Tamanho inicial preferido: o conteúdo da loja (1152 px) com folga dos lados.
const Size _preferredWindowSize = Size(1366, 860);

/// Abaixo disso o cabeçalho e as grades da loja não cabem.
const Size _minimumWindowSize = Size(800, 600);

/// Prepara a janela antes do primeiro quadro: tamanho, posição, título e a
/// barra de título nativa escondida, porque a Can desenha a própria barra com
/// as cores do manual. A janela continua com borda, sombra, redimensionamento
/// e os atalhos de encaixe do Windows (Win + setas).
Future<void> configureMainWindow() async {
  await windowManager.ensureInitialized();
  final windowOptions = WindowOptions(
    size: _initialWindowSizeFor(WidgetsBinding.instance.platformDispatcher.displays.firstOrNull),
    minimumSize: _minimumWindowSize,
    center: true,
    title: '${AppConfig.appName} | Loja de jogos',
    backgroundColor: AppColors.backgroundBase,
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: false,
  );
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });
}

// Em telas menores (ou com zoom de 125% e 150% do Windows), a janela abre
// menor que a tela, para a barra de título nunca ficar fora dela.
Size _initialWindowSizeFor(Display? display) {
  if (display == null) {
    return _preferredWindowSize;
  }
  final logicalScreenSize = display.size / display.devicePixelRatio;
  return Size(
    math.max(_minimumWindowSize.width, math.min(_preferredWindowSize.width, logicalScreenSize.width * 0.9)),
    math.max(_minimumWindowSize.height, math.min(_preferredWindowSize.height, logicalScreenSize.height * 0.85)),
  );
}

/// Implementação de [DesktopWindow] com o plugin window_manager.
class WindowManagerDesktopWindow with WindowListener implements DesktopWindow {
  WindowManagerDesktopWindow() {
    windowManager.addListener(this);
    windowManager.isMaximized().then((isMaximized) => _isMaximized.value = isMaximized);
  }

  final ValueNotifier<bool> _isMaximized = ValueNotifier(false);

  @override
  ValueListenable<bool> get isMaximized => _isMaximized;

  @override
  Future<void> setTitle(String title) => windowManager.setTitle(title);

  @override
  Future<void> minimize() => windowManager.minimize();

  @override
  Future<void> toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Future<void> close() => windowManager.close();

  @override
  Future<void> startDragging() => windowManager.startDragging();

  @override
  void onWindowMaximize() => _isMaximized.value = true;

  @override
  void onWindowUnmaximize() => _isMaximized.value = false;

  @override
  void onWindowRestore() {
    windowManager.isMaximized().then((isMaximized) => _isMaximized.value = isMaximized);
  }
}
