import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app/can_app.dart';
import 'app/di/service_locator.dart';
import 'app/window/window_manager_desktop_window.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Só os traços de ícone usados entram no build de release.
  LucideIcons.forceCompileTimeTreeShaking();

  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
  await configureMainWindow();
  await configureDependencies();

  runApp(const CanApp());
}
