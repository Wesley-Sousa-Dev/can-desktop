import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../platform/desktop_window.dart';

/// Título da tela atual, mostrado na barra de título da Can e no título da
/// janela (barra de tarefas e Alt+Tab), como a aba do navegador mostrava.
class WindowTitleController extends ValueNotifier<String> {
  WindowTitleController(this._window) : super(_defaultTitle);

  static const String _defaultTitle = 'Loja de jogos';

  final DesktopWindow _window;

  void setPageTitle(String pageTitle) {
    if (value == pageTitle) {
      return;
    }
    value = pageTitle;
    _window.setTitle('$pageTitle | ${AppConfig.appName}');
  }
}
