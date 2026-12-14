import 'dart:io';

import 'package:can_desktop/presentation/theme/app_colors.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// Contraste das cores do manual, pela fórmula da WCAG. É exato, ao contrário
// do textContrastGuideline do Flutter, que mede pixels e, em letras finas de
// 14 px, sublinhadas ou dentro de tabelas, lê a borda suavizada da letra e
// acusa contrastes que não existem. Como as telas só usam estas cores (o
// último teste garante), conferir os pares garante o contraste de tudo.

double _contrastRatio(Color first, Color second) {
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final lighter = firstLuminance > secondLuminance ? firstLuminance : secondLuminance;
  final darker = firstLuminance > secondLuminance ? secondLuminance : firstLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

const Map<String, Color> _darkBackgrounds = {
  'background': AppColors.background,
  'panel': AppColors.panel,
  'card': AppColors.card,
  'backgroundBase': AppColors.backgroundBase,
};

void _expectContrast(String pair, Color foreground, Color background, double minimum) {
  final ratio = _contrastRatio(foreground, background);
  expect(ratio, greaterThanOrEqualTo(minimum), reason: '$pair: ${ratio.toStringAsFixed(2)}:1');
}

void main() {
  group('texto: pelo menos 4,5:1 (1.4.3)', () {
    const textColors = {
      'title': AppColors.title,
      'subtitle': AppColors.subtitle,
      'placeholder': AppColors.placeholder,
      'primaryFocus (links)': AppColors.primaryFocus,
      'errorText': AppColors.errorText,
      'tag (marcadores)': AppColors.tag,
    };
    for (final MapEntry(key: textName, value: textColor) in textColors.entries) {
      for (final MapEntry(key: backgroundName, value: backgroundColor) in _darkBackgrounds.entries) {
        test('$textName sobre $backgroundName', () {
          _expectContrast('$textName sobre $backgroundName', textColor, backgroundColor, 4.5);
        });
      }
    }

    test('texto dos botões primários (title sobre primary e primaryHover)', () {
      _expectContrast('title sobre primary', AppColors.title, AppColors.primary, 4.5);
      _expectContrast('title sobre primaryHover', AppColors.title, AppColors.primaryHover, 4.5);
    });

    test('texto sobre as cores de destaque usa onAccent', () {
      _expectContrast('onAccent sobre cta', AppColors.onAccent, AppColors.cta, 4.5);
      _expectContrast('onAccent sobre destructive', AppColors.onAccent, AppColors.destructive, 4.5);
      _expectContrast('onAccent sobre tag', AppColors.onAccent, AppColors.tag, 4.5);
    });
  });

  group('componentes e foco: pelo menos 3:1 (1.4.11)', () {
    const componentColors = {
      'borderInput (borda de campo)': AppColors.borderInput,
      'primaryFocus (contorno de foco)': AppColors.primaryFocus,
      'destructive (borda e ícone de erro)': AppColors.destructive,
    };
    for (final MapEntry(key: componentName, value: componentColor) in componentColors.entries) {
      for (final MapEntry(key: backgroundName, value: backgroundColor) in _darkBackgrounds.entries) {
        test('$componentName sobre $backgroundName', () {
          _expectContrast('$componentName sobre $backgroundName', componentColor, backgroundColor, 3);
        });
      }
    }
  });

  test('as telas só usam as cores do manual, e nenhum texto usa uma cor sem contraste', () {
    final rawColor = RegExp(r'Color\(0x|(?<![A-Za-z])Colors\.(?!transparent)');
    // Cores que não têm 4,5:1 sobre os fundos escuros. Podem pintar fundos,
    // bordas e ícones, mas nunca um texto.
    final lowContrastText = RegExp(
      r'withColor\(AppColors\.(destructive|disabled|cta|primary|primaryHover|border|borderInput|card|panel|background|backgroundBase|onAccent)\)',
    );
    final allowedOnAccentText = RegExp(r'withColor\(AppColors\.onAccent\)');
    final problems = <String>[];
    final widgetFiles = Directory('lib/presentation')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (file) => file.path.endsWith('.dart') && !file.path.replaceAll(r'\', '/').contains('presentation/theme/'),
        );
    for (final file in widgetFiles) {
      final lines = file.readAsLinesSync();
      for (final (index, line) in lines.indexed) {
        if (line.trimLeft().startsWith('//')) {
          continue;
        }
        if (rawColor.hasMatch(line)) {
          problems.add('${file.path}:${index + 1}: cor fora do manual');
        }
        // onAccent é o texto certo sobre cta, destructive e tag, e só aparece sobre eles.
        if (lowContrastText.hasMatch(line) && !allowedOnAccentText.hasMatch(line)) {
          problems.add('${file.path}:${index + 1}: texto numa cor sem contraste');
        }
      }
    }
    expect(problems, isEmpty);
  });
}
