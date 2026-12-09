import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/shell_services.dart';
import '../../theme/app_colors.dart';
import 'site_header.dart';
import 'window_title_bar.dart';

class _GoBackIntent extends Intent {
  const _GoBackIntent();
}

class _GoForwardIntent extends Intent {
  const _GoForwardIntent();
}

/// Moldura de todas as telas, como um BorderLayout do Swing: barra de título
/// e cabeçalho ao norte, a tela atual no centro. Também liga os atalhos de
/// voltar e avançar do teclado e dos botões laterais do mouse.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final history = ShellServices.of(context).navigationHistory;
    return Listener(
      onPointerDown: (event) {
        if (event.buttons & kBackMouseButton != 0) {
          history.goBack();
        } else if (event.buttons & kForwardMouseButton != 0) {
          history.goForward();
        }
      },
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): _GoBackIntent(),
          SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): _GoForwardIntent(),
          SingleActivator(LogicalKeyboardKey.browserBack): _GoBackIntent(),
          SingleActivator(LogicalKeyboardKey.browserForward): _GoForwardIntent(),
        },
        child: Actions(
          actions: {
            _GoBackIntent: CallbackAction<_GoBackIntent>(onInvoke: (_) => history.goBack()),
            _GoForwardIntent: CallbackAction<_GoForwardIntent>(onInvoke: (_) => history.goForward()),
          },
          child: Material(
            color: AppColors.background,
            child: FocusTraversalGroup(
              policy: WidgetOrderTraversalPolicy(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const WindowTitleBar(),
                  SiteHeader(currentPath: currentPath),
                  // O child é o Navigator das telas, que tem o próprio Overlay: o
                  // que uma tela abre por cima (como a cápsula ampliada) fica
                  // abaixo do cabeçalho, sem cobri-lo.
                  Expanded(child: ClipRect(child: child)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
