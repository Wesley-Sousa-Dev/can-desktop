import 'package:flutter/foundation.dart';

/// A janela do Windows, do ponto de vista da interface. As telas falam com
/// esta abstração, e não com o plugin (window_manager): assim os widgets podem
/// ser testados sem uma janela de verdade e o plugin pode ser trocado sem
/// mexer neles (princípio da inversão de dependência).
abstract interface class DesktopWindow {
  /// Se a janela está maximizada, para o botão alternar entre maximizar e restaurar.
  ValueListenable<bool> get isMaximized;

  /// Título da janela, mostrado na barra de tarefas e no Alt+Tab.
  Future<void> setTitle(String title);

  Future<void> minimize();

  Future<void> toggleMaximize();

  Future<void> close();

  /// Começa a arrastar a janela pela barra de título desenhada pela Can.
  Future<void> startDragging();
}

/// Janela que não faz nada, para testes e ferramentas.
class NoopDesktopWindow implements DesktopWindow {
  NoopDesktopWindow();

  @override
  final ValueNotifier<bool> isMaximized = ValueNotifier(false);

  @override
  Future<void> setTitle(String title) async {}

  @override
  Future<void> minimize() async {}

  @override
  Future<void> toggleMaximize() async => isMaximized.value = !isMaximized.value;

  @override
  Future<void> close() async {}

  @override
  Future<void> startDragging() async {}
}
