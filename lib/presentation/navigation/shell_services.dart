import 'package:flutter/widgets.dart';

import 'navigation_history.dart';
import 'window_title_controller.dart';

/// Serviços da moldura da janela, disponíveis para qualquer tela. Ficam num
/// InheritedWidget próprio porque são Listenables: quem precisa reagir às
/// mudanças escuta o objeto diretamente (ListenableBuilder).
class ShellServices extends InheritedWidget {
  const ShellServices({
    super.key,
    required this.navigationHistory,
    required this.windowTitleController,
    required super.child,
  });

  final NavigationHistory navigationHistory;
  final WindowTitleController windowTitleController;

  static ShellServices of(BuildContext context) {
    final services = context.getInheritedWidgetOfExactType<ShellServices>();
    assert(services != null, 'ShellServices não encontrado acima deste widget.');
    return services!;
  }

  @override
  bool updateShouldNotify(ShellServices oldWidget) {
    return navigationHistory != oldWidget.navigationHistory || windowTitleController != oldWidget.windowTitleController;
  }
}
