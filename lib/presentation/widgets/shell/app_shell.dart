import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/shell_services.dart';
import '../../theme/app_colors.dart';
import '../ui/buttons.dart';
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
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Agrupa os focos da tela atual, para o link de pular achar o primeiro deles.
  final FocusNode _pageContentFocusNode = FocusNode(
    debugLabel: 'page content',
    skipTraversal: true,
    canRequestFocus: false,
  );

  @override
  void dispose() {
    _pageContentFocusNode.dispose();
    super.dispose();
  }

  // O primeiro controle da tela na ordem dos widgets, que é a ordem do Tab. Os
  // escopos (do Navigator e de cada rota) não são controles: focar um deles
  // deixaria o foco invisível e o Narrador sem nada para ler.
  void _skipToPageContent() {
    _pageContentFocusNode.traversalDescendants.where((node) => node is! FocusScopeNode).firstOrNull?.requestFocus();
  }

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
                  _SkipToContentLink(onSkip: _skipToPageContent),
                  const WindowTitleBar(),
                  SiteHeader(currentPath: widget.currentPath),
                  // O child é o Navigator das telas, que tem o próprio Overlay: o
                  // que uma tela abre por cima (como a cápsula ampliada) fica
                  // abaixo do cabeçalho, sem cobri-lo.
                  Expanded(
                    child: Focus(
                      focusNode: _pageContentFocusNode,
                      includeSemantics: false,
                      child: ClipRect(child: widget.child),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Pular para o conteúdo principal" (WCAG 2.4.1), o primeiro item do Tab,
/// como no site. Fica sem altura até receber o foco do teclado; aí aparece no
/// topo da janela e leva o foco à primeira parte da tela, sem passar de novo
/// pela barra de título e pelo cabeçalho.
class _SkipToContentLink extends StatefulWidget {
  const _SkipToContentLink({required this.onSkip});

  final VoidCallback onSkip;

  @override
  State<_SkipToContentLink> createState() => _SkipToContentLinkState();
}

class _SkipToContentLinkState extends State<_SkipToContentLink> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'skip to content');

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.backgroundBase,
      child: ClipRect(
        child: Align(
          alignment: Alignment.topLeft,
          heightFactor: _focusNode.hasFocus ? 1 : 0,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: CanButton(
              label: 'Pular para o conteúdo principal',
              focusNode: _focusNode,
              horizontalPadding: 16,
              onPressed: widget.onSkip,
            ),
          ),
        ),
      ),
    );
  }
}
