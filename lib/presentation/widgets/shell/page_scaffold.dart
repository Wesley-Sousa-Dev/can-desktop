import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/app_routes.dart';
import '../../navigation/shell_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../ui/buttons.dart';
import 'site_header.dart';

/// Esqueleto de toda tela: conteúdo centralizado com a largura máxima do
/// site, rolagem com barra própria e o rodapé no fim. Também atualiza o
/// título da janela, como a aba do navegador.
class PageScaffold extends StatefulWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.gap = 32,
    this.maxWidth = AppSizes.contentMaxWidth,
    this.verticalPadding = 24,
    this.scrollController,
  });

  /// Título da tela na janela, como o title da página no site.
  final String title;
  final List<Widget> children;

  /// Espaço entre os blocos da tela (o gap do site).
  final double gap;
  final double maxWidth;
  final double verticalPadding;
  final ScrollController? scrollController;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold> {
  ScrollController? _internalScrollController;

  ScrollController get _scrollController =>
      widget.scrollController ?? (_internalScrollController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _updateWindowTitle();
  }

  @override
  void didUpdateWidget(PageScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title) {
      _updateWindowTitle();
    }
  }

  // Como o anunciador de rotas do Next no site: o foco não muda sozinho ao
  // trocar de tela, então o leitor de tela ouve o nome da tela nova. A
  // primeira tela, ao abrir o app, não é anunciada (o Windows já lê a janela).
  void _updateWindowTitle() {
    final titleController = ShellServices.of(context).windowTitleController;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final isFirstPage = !titleController.hasShownPage;
      if (titleController.setPageTitle(widget.title) && !isFirstPage) {
        unawaited(SemanticsService.sendAnnouncement(View.of(context), widget.title, TextDirection.ltr));
      }
    });
  }

  @override
  void dispose() {
    _internalScrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // O Tab segue a ordem dos widgets, como a ordem do HTML no site. A ordem
    // de leitura padrão do Flutter pularia campos com dica, que ficam mais baixos.
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.maxWidth),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSizes.pagePadding, vertical: widget.verticalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: widget.gap,
                      children: widget.children,
                    ),
                  ),
                ),
              ),
            ),
            // O rodapé fica no fim da janela mesmo quando a tela tem pouco conteúdo.
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [SiteFooter()]),
            ),
          ],
        ),
      ),
    );
  }
}

const List<NavigationLink> _footerLinks = [
  NavigationLink(AppRoutes.store, 'Loja'),
  NavigationLink(AppRoutes.library, 'Biblioteca'),
  NavigationLink(AppRoutes.wishlist, 'Lista de desejos'),
  NavigationLink(AppRoutes.cart, 'Carrinho'),
];

class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    return Container(
      margin: const EdgeInsets.only(top: 64),
      decoration: const BoxDecoration(
        color: AppColors.backgroundBase,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          _FooterRow(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding, vertical: 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      const Logo(),
                      Text(
                        'A Can é uma loja de jogos fictícia, criada para a disciplina de '
                        'Programação para Interface de Usuário da Unijuí. Jogos e preços vêm '
                        'da Steam e da CheapShark; as compras são simuladas e nada é cobrado.',
                        style: AppTextStyles.small.withColor(AppColors.subtitle),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  container: true,
                  label: 'Rodapé',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      for (final link in _footerLinks)
                        TextLink(
                          label: link.label,
                          minHeight: AppSizes.minTarget,
                          color: AppColors.subtitle,
                          isAlwaysUnderlined: false,
                          onPressed: () => context.go(link.path),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: _FooterRow(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding, vertical: 16),
              child: Text(
                '© $currentYear Can. Projeto acadêmico.',
                style: AppTextStyles.small.withColor(AppColors.subtitle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterRow extends StatelessWidget {
  const _FooterRow({required this.child, required this.padding});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
        child: Padding(
          padding: padding,
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    );
  }
}
