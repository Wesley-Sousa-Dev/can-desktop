import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/formatting/text_format.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';

/// Título de seção (h2) com descrição opcional, como o do site.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.description, this.bottomSpacing = 20});

  final String title;
  final String? description;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(toDisplayUpperCase(title), style: AppTextStyles.xLarge.trackingWide)),
          if (description != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(description!, style: AppTextStyles.medium.withColor(AppColors.subtitle)),
            ),
        ],
      ),
    );
  }
}

/// Caixa da barra lateral da página do jogo, como os blocos da direita na Steam.
class SidePanel extends StatelessWidget {
  const SidePanel({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              toDisplayUpperCase(title),
              style: AppTextStyles.medium.emphasized.trackingWide.withColor(AppColors.subtitle),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Mantém a ordem do Tab em volta de um LayoutBuilder. O que ele constrói só
/// nasce na fase de layout, depois dos irmãos, e o WidgetOrderTraversalPolicy
/// segue a ordem em que os focos nascem: sem o grupo, os campos de uma grade
/// iriam para o fim da ordem do Tab. O grupo nasce na hora certa e, por
/// dentro, segue a ordem dos itens.
class LayoutFocusOrder extends StatelessWidget {
  const LayoutFocusOrder({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(policy: WidgetOrderTraversalPolicy(), child: child);
}

/// Grade com colunas de mesma largura, como a do CSS grid do site. Os itens
/// de cada linha ficam com a mesma altura (o "align-items: stretch" do CSS).
class CanGrid extends StatelessWidget {
  const CanGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spans,
    this.columnGap = 16,
    this.rowGap = 16,
    this.stretchRows = true,
  });

  final int columns;
  final List<Widget> children;

  /// Quantas colunas cada item ocupa (col-span). Sem a lista, todos ocupam uma.
  final List<int>? spans;
  final double columnGap;
  final double rowGap;
  final bool stretchRows;

  @override
  Widget build(BuildContext context) {
    return LayoutFocusOrder(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columnWidth = (constraints.maxWidth - columnGap * (columns - 1)) / columns;
          final rows = <Widget>[];
          var currentRow = <Widget>[];
          var usedColumns = 0;

          void closeRow() {
            if (currentRow.isEmpty) {
              return;
            }
            final row = Row(
              crossAxisAlignment: stretchRows ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
              children: currentRow,
            );
            rows.add(stretchRows ? IntrinsicHeight(child: row) : row);
            currentRow = <Widget>[];
            usedColumns = 0;
          }

          for (var index = 0; index < children.length; index++) {
            final span = math.min(spans?[index] ?? 1, columns);
            if (usedColumns + span > columns) {
              closeRow();
            }
            if (currentRow.isNotEmpty) {
              currentRow.add(SizedBox(width: columnGap));
            }
            currentRow.add(SizedBox(width: columnWidth * span + columnGap * (span - 1), child: children[index]));
            usedColumns += span;
          }
          closeRow();

          return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: rowGap, children: rows);
        },
      ),
    );
  }
}

/// Duas colunas com proporções fixas (como "lg:grid-cols-3" com uma coluna
/// ocupando duas), alinhadas pelo topo.
class SplitColumns extends StatelessWidget {
  const SplitColumns({
    super.key,
    required this.leading,
    required this.trailing,
    this.leadingSpan = 2,
    this.trailingSpan = 1,
    this.gap = 24,
    this.leadingWidth,
  });

  final Widget leading;
  final Widget trailing;
  final int leadingSpan;
  final int trailingSpan;
  final double gap;

  /// Largura fixa da primeira coluna, como o painel de filtros de 16rem.
  final double? leadingWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutFocusOrder(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double firstWidth;
          final double secondWidth;
          if (leadingWidth != null) {
            firstWidth = leadingWidth!;
            secondWidth = constraints.maxWidth - gap - firstWidth;
          } else {
            final columns = leadingSpan + trailingSpan;
            final columnWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
            firstWidth = columnWidth * leadingSpan + gap * (leadingSpan - 1);
            secondWidth = columnWidth * trailingSpan + gap * (trailingSpan - 1);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: firstWidth, child: leading),
              SizedBox(width: gap),
              SizedBox(width: secondWidth, child: trailing),
            ],
          );
        },
      ),
    );
  }
}

/// Caixa de borda tracejada dos estados vazios ("Seu carrinho está vazio").
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color = AppColors.borderInput,
    this.strokeWidth = 1,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(color: color, strokeWidth: strokeWidth),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  double get _dashLength => 4 * strokeWidth;
  double get _gapLength => 3 * strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()..addRRect(AppRadii.largeAll.toRRect((Offset.zero & size).deflate(strokeWidth / 2)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    for (final metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + _dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + _gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Estado vazio padrão: ícone, título, texto e ações, dentro da caixa tracejada.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actions = const [],
    this.iconColor = AppColors.primaryFocus,
    this.titleFocusNode,
  });

  final IconData icon;
  final String title;
  final String? message;
  final List<Widget> actions;
  final Color iconColor;

  /// Permite levar o foco ao título, como depois de remover o último jogo.
  final FocusNode? titleFocusNode;

  @override
  Widget build(BuildContext context) {
    Widget heading = Semantics(header: true, child: Text(title, style: AppTextStyles.xLarge));
    if (titleFocusNode != null) {
      heading = Focus(focusNode: titleFocusNode, child: heading);
    }
    return SizedBox(
      width: double.infinity,
      child: DashedBorderBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(icon, size: 32, color: iconColor),
            heading,
            if (message != null) Text(message!, style: AppTextStyles.medium.withColor(AppColors.subtitle)),
            if (actions.isNotEmpty) Wrap(spacing: 12, runSpacing: 12, children: actions),
          ],
        ),
      ),
    );
  }
}

/// Título principal de uma tela (h1), em maiúsculas como no site.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.isUpperCase = true, this.style});

  final String title;
  final bool isUpperCase;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(isUpperCase ? toDisplayUpperCase(title) : title, style: style ?? AppTextStyles.xxxLarge),
    );
  }
}
