import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../platform/desktop_window.dart';

/// Título da tela atual, mostrado na barra de título da Can e no título da
/// janela (barra de tarefas e Alt+Tab), como a aba do navegador mostrava.
class WindowTitleController extends ValueNotifier<String> {
  WindowTitleController(this._window) : super(_defaultTitle);

  static const String _defaultTitle = 'Loja de jogos';

  final DesktopWindow _window;

  bool _hasShownPage = false;

  /// Se alguma tela já pôs o título. A primeira, ao abrir o app, não é anunciada.
  bool get hasShownPage => _hasShownPage;

  /// Devolve se o título mudou.
  bool setPageTitle(String pageTitle) {
    _hasShownPage = true;
    if (value == pageTitle) {
      return false;
    }
    value = pageTitle;
    _window.setTitle('$pageTitle | ${AppConfig.appName}');
    return true;
  }
}
