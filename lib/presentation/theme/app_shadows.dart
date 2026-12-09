import 'package:flutter/painting.dart';

/// Sombras do manual. Os quatro números do manual foram lidos como blur, X, Y
/// e opacidade, em preto (interpretação ainda a confirmar com o design).
abstract final class AppShadows {
  static const List<BoxShadow> soft = [BoxShadow(offset: Offset(0, 2), blurRadius: 2, color: Color(0x26000000))];
  static const List<BoxShadow> medium = [BoxShadow(offset: Offset(0, 4), blurRadius: 8, color: Color(0x26000000))];
  static const List<BoxShadow> strong = [BoxShadow(offset: Offset(0, 8), blurRadius: 16, color: Color(0x33000000))];
}

/// Raios de borda do Tailwind usados no site.
abstract final class AppRadii {
  static const Radius small = Radius.circular(4);
  static const Radius medium = Radius.circular(6);
  static const Radius large = Radius.circular(8);
  static const Radius full = Radius.circular(9999);

  static const BorderRadius smallAll = BorderRadius.all(small);
  static const BorderRadius mediumAll = BorderRadius.all(medium);
  static const BorderRadius largeAll = BorderRadius.all(large);
  static const BorderRadius fullAll = BorderRadius.all(full);
}

/// Medidas que se repetem em todas as telas.
abstract final class AppSizes {
  /// Alvo mínimo de clique, como o min-h-11 do site (44 px, WCAG 2.5.5).
  static const double minTarget = 44;

  /// Largura máxima do conteúdo (max-w-6xl).
  static const double contentMaxWidth = 1152;

  /// Margem lateral do conteúdo (px-6).
  static const double pagePadding = 24;
}
