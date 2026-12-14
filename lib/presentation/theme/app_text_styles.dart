import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Escala tipográfica do manual. De x-large para cima, Rajdhani 600 com
/// entrelinha 1,2; de large para baixo, Roboto 400 (ou 500 em botões, preços e
/// destaques) com entrelinha 1,5, que atende o critério AAA 1.4.8 da WCAG.
abstract final class AppTextStyles {
  static const String displayFontFamily = 'Rajdhani';
  static const String bodyFontFamily = 'Roboto';

  static const TextStyle _display = TextStyle(
    fontFamily: displayFontFamily,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AppColors.title,
  );

  static const TextStyle _body = TextStyle(
    fontFamily: bodyFontFamily,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.title,
  );

  /// 48 px, Rajdhani.
  static final TextStyle xxxxLarge = _display.copyWith(fontSize: 48);

  /// 40 px, Rajdhani.
  static final TextStyle xxxLarge = _display.copyWith(fontSize: 40);

  /// 32 px, Rajdhani.
  static final TextStyle xxLarge = _display.copyWith(fontSize: 32);

  /// 24 px, Rajdhani.
  static final TextStyle xLarge = _display.copyWith(fontSize: 24);

  /// 20 px, Roboto.
  static final TextStyle large = _body.copyWith(fontSize: 20);

  /// 16 px, Roboto.
  static final TextStyle medium = _body.copyWith(fontSize: 16);

  /// 14 px, Roboto.
  static final TextStyle small = _body.copyWith(fontSize: 14);
}

/// Atalhos para os ajustes que o manual permite sobre a escala.
extension AppTextStyleVariants on TextStyle {
  /// Roboto 500: botões, preços e destaques.
  TextStyle get emphasized => copyWith(fontWeight: FontWeight.w500);

  TextStyle withColor(Color color) => copyWith(color: color);

  /// tracking-wide do Tailwind: 0,025em.
  TextStyle get trackingWide => copyWith(letterSpacing: (fontSize ?? 16) * 0.025);

  /// tracking-wider do Tailwind: 0,05em.
  TextStyle get trackingWider => copyWith(letterSpacing: (fontSize ?? 16) * 0.05);

  /// tracking-widest do Tailwind: 0,1em.
  TextStyle get trackingWidest => copyWith(letterSpacing: (fontSize ?? 16) * 0.1);
}
