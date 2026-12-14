import 'package:flutter/painting.dart';

/// Cores do manual de identidade visual (ver AGENTS.md). Use só estas: não
/// escreva Color(0xFF...) nem Colors.* nos widgets.
abstract final class AppColors {
  // Primária
  /// Foco e links. Única cor primária com contraste para texto sobre o fundo escuro.
  static const Color primaryFocus = Color(0xFFA78BFA);
  static const Color primary = Color(0xFF7C3AED);
  static const Color primaryHover = Color(0xFF5B21B6);

  // Secundárias: cada uma tem uma função fixa.
  /// Marcadores (tags) e selo "Novo".
  static const Color tag = Color(0xFF06B6D4);

  /// Ações destrutivas, como a exclusão da conta.
  static const Color destructive = Color(0xFFEF4444);

  /// Chamada para ação: comprar, finalizar e desconto.
  static const Color cta = Color(0xFF10B981);

  // Neutras
  static const Color placeholder = Color(0xFF94A3B8);

  /// Divisórias decorativas. Campos de formulário usam [borderInput].
  static const Color border = Color(0xFF334155);
  static const Color card = Color(0xFF1E293B);
  static const Color background = Color(0xFF0F172A);
  static const Color panel = Color(0xFF131B2E);
  static const Color backgroundBase = Color(0xFF090D16);

  // Texto
  static const Color disabled = Color(0xFF64748B);
  static const Color subtitle = Color(0xFF94A3B8);
  static const Color title = Color(0xFFF8FAFC);

  // Acessibilidade (aprovadas em 03/11/2026)
  /// Texto sobre CTA, destrutivo e tag. Nunca use texto claro sobre essas cores.
  static const Color onAccent = Color(0xFF090D16);
  static const Color errorText = Color(0xFFF87171);
  static const Color borderInput = Color(0xFF64748B);
}
