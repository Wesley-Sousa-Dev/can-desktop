import 'package:can_desktop/domain/entities/genre.dart';
import 'package:can_desktop/presentation/navigation/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

// Verificações automáticas da WCAG em todas as telas, com o app inteiro:
//   - todo alvo clicável tem nome para o leitor de tela (4.1.2);
//   - todo alvo tem pelo menos 44 × 44 px, o mínimo do manual da Can (2.5.8 pede 24);
//   - nada transborda na janela larga, na menor janela permitida (1.4.10) nem
//     com o texto a 200% (1.4.4): um transbordamento é um erro de layout e
//     derruba o teste.
// O contraste fica em color_contrast_test.dart, calculado pelas cores do
// manual. Estas verificações não substituem o teste com o Narrador, mas pegam
// as regressões mais comuns.

class _Screen {
  const _Screen(this.name, this.location, {this.isSignedIn = false});

  final String name;
  final String location;
  final bool isSignedIn;
}

final List<_Screen> _screens = [
  const _Screen('loja', AppRoutes.store),
  _Screen('busca', AppRoutes.searchFor(searchTerm: 'lata')),
  _Screen('gênero', AppRoutes.genre(GenreId.action)),
  _Screen('jogo', AppRoutes.game('1')),
  _Screen('jogo em dólar', AppRoutes.game('3')),
  _Screen('jogo sem preço', AppRoutes.game('5')),
  const _Screen('entrar', AppRoutes.login),
  const _Screen('criar conta', AppRoutes.signup),
  const _Screen('página inexistente', '/pagina-que-nao-existe'),
  const _Screen('carrinho fora da conta', AppRoutes.cart),
  const _Screen('perfil', AppRoutes.profile, isSignedIn: true),
  const _Screen('carrinho', AppRoutes.cart, isSignedIn: true),
  const _Screen('pagamento', AppRoutes.checkout, isSignedIn: true),
  const _Screen('lista de desejos', AppRoutes.wishlist, isSignedIn: true),
  const _Screen('biblioteca', AppRoutes.library, isSignedIn: true),
];

class _Window {
  const _Window(this.name, this.size, {this.textScaleFactor = 1});

  final String name;
  final Size size;
  final double textScaleFactor;
}

// A largura de 1366 usa o layout largo; a de 800, a menor janela permitida, o
// estreito. O texto a 200% é o ajuste "Tamanho do texto" do Windows (1.4.4).
// As janelas são bem altas para a tela inteira ser montada de uma vez.
const List<_Window> _windows = [
  _Window('1366 px', Size(1366, 6000)),
  _Window('800 px', Size(800, 6000)),
  _Window('texto a 200%', Size(1366, 9000), textScaleFactor: 2),
];

void main() {
  for (final window in _windows) {
    for (final screen in _screens) {
      group('${window.name}, tela: ${screen.name}', () {
        Future<void> openScreen(WidgetTester tester) => pumpCanApp(
          tester,
          location: screen.location,
          isSignedIn: screen.isSignedIn,
          windowSize: window.size,
          textScaleFactor: window.textScaleFactor,
        );

        testWidgets('todo alvo clicável tem nome', (tester) async {
          final semantics = tester.ensureSemantics();
          await openScreen(tester);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          semantics.dispose();
          await closeCanApp(tester);
        });

        testWidgets('todo alvo tem pelo menos 44 × 44 px', (tester) async {
          final semantics = tester.ensureSemantics();
          await openScreen(tester);
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          semantics.dispose();
          await closeCanApp(tester);
        });
      });
    }
  }
}
