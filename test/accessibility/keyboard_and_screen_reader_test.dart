import 'package:can_desktop/presentation/navigation/app_routes.dart';
import 'package:can_desktop/presentation/pages/game/game_page.dart';
import 'package:can_desktop/presentation/widgets/forms/form_fields.dart';
import 'package:can_desktop/presentation/widgets/shell/page_scaffold.dart';
import 'package:can_desktop/presentation/widgets/shell/site_header.dart';
import 'package:can_desktop/presentation/widgets/ui/buttons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

// Comportamentos de teclado e de leitor de tela que o site tinha e que as
// verificações automáticas não pegam. Cada um já quebrou uma vez no app.

BuildContext? get _focusedContext => FocusManager.instance.primaryFocus?.context;

bool _isFocusInside<T extends Widget>() => _focusedContext?.findAncestorWidgetOfExactType<T>() != null;

/// Rótulo do campo de formulário que está com o foco.
String? _focusedFieldLabel() {
  final context = _focusedContext;
  return context?.findAncestorWidgetOfExactType<CanTextField>()?.label ??
      context?.findAncestorWidgetOfExactType<DateField>()?.label;
}

/// Mensagens enviadas ao leitor de tela pelo canal de acessibilidade.
List<String> _recordAnnouncements(WidgetTester tester) {
  final announcements = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
    message,
  ) async {
    if (message is Map && message['type'] == 'announce') {
      announcements.add((message['data'] as Map)['message'] as String);
    }
    return null;
  });
  addTearDown(
    () =>
        tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, null),
  );
  return announcements;
}

void main() {
  testWidgets('o link de pular aparece ao entrar na moldura e leva o foco de volta à tela (2.4.1)', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.cart);
    final skipLink = find.text('Pular para o conteúdo principal');
    expect(skipLink.hitTestable(), findsNothing, reason: 'sem o foco, o link fica escondido');

    // Ao abrir uma tela, o foco já está nela: o Tab percorre a tela e, ao
    // terminar, chega ao link de pular, antes do cabeçalho.
    var presses = 0;
    while (_focusedContext?.findAncestorWidgetOfExactType<CanButton>()?.label != 'Pular para o conteúdo principal') {
      expect(presses++, lessThan(60), reason: 'o Tab nunca chegou ao link de pular');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(skipLink.hitTestable(), findsOneWidget, reason: 'com o foco, o link aparece');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_isFocusInside<SiteHeader>(), isTrue, reason: 'depois do link vem o cabeçalho');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(_isFocusInside<SiteHeader>(), isFalse);
    expect(_isFocusInside<PageScaffold>(), isTrue, reason: 'o Enter leva o foco para a tela');
    expect(skipLink.hitTestable(), findsNothing);

    await closeCanApp(tester);
  });

  testWidgets('trocar de tela anuncia o nome da tela nova; abrir o app não anuncia nada', (tester) async {
    final announcements = _recordAnnouncements(tester);
    await pumpCanApp(tester, location: AppRoutes.store);
    expect(announcements, isEmpty);

    await tester.tap(find.text('LISTA DE DESEJOS'));
    await settleApp(tester);
    expect(announcements, isNotEmpty);
    expect(announcements.last, isNot(contains('Loja')));

    await closeCanApp(tester);
  });

  testWidgets('no cadastro, o Tab segue a ordem da tela: nome, apelido e data', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.signup);

    await tester.tap(
      find.descendant(
        of: find.byWidgetPredicate((widget) => widget is CanTextField && widget.label == 'Nome completo'),
        matching: find.byType(TextField),
      ),
    );
    await tester.pump();
    expect(_focusedFieldLabel(), 'Nome completo');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_focusedFieldLabel(), 'Apelido');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_focusedFieldLabel(), 'Data de nascimento');

    await closeCanApp(tester);
  });

  testWidgets('clicar numa sugestão da busca abre o jogo, mesmo com a tela redesenhando no meio do clique', (
    tester,
  ) async {
    await pumpCanApp(tester, location: AppRoutes.store);
    await tester.enterText(find.byType(TextField).first, 'Órbita');
    await settleApp(tester);

    // O mesmo jogo também aparece na loja: a sugestão é a que está na lista "Resultados da pesquisa".
    final suggestionsList = find
        .ancestor(of: find.text('Resultados da pesquisa'), matching: find.byType(TapRegion))
        .first;
    final suggestion = find.descendant(of: suggestionsList, matching: find.text('Órbita Zero'));
    // Um clique de verdade leva alguns quadros entre apertar e soltar o botão.
    final gesture = await tester.startGesture(tester.getCenter(suggestion), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await settleApp(tester);

    expect(find.byType(GamePage), findsOneWidget);
    await closeCanApp(tester);
  });

  testWidgets('a descrição do jogo é texto comum, sem paradas no Tab', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.game('1'), windowSize: const Size(1366, 3000));
    expect(find.text('Primeiro parágrafo.'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(1), reason: 'só o campo de busca da loja');
    await closeCanApp(tester);
  });

  testWidgets('a coluna lateral do jogo é lida item a item, e não num texto só', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCanApp(tester, location: AppRoutes.game('1'), windowSize: const Size(1366, 3000));
    expect(find.bySemanticsLabel('Um jogador'), findsOneWidget);
    expect(find.bySemanticsLabel('Não recomendado para menores de 14 anos'), findsOneWidget);
    semantics.dispose();
    await closeCanApp(tester);
  });

  testWidgets('a confirmação de exclusão de conta começa no "Cancelar" e fecha com Esc (3.3.4)', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.profile, isSignedIn: true, windowSize: const Size(1366, 3000));
    await tester.tap(find.text('Excluir minha conta'));
    await settleApp(tester);

    expect(find.text('Excluir a conta maria_gamer?'), findsOneWidget);
    expect(_focusedContext?.widget, isNotNull);
    expect(
      find
          .ancestor(of: find.text('Cancelar'), matching: find.byType(Focus))
          .evaluate()
          .any((element) => (element.widget as Focus).focusNode?.hasFocus ?? false),
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleApp(tester);
    expect(find.text('Excluir a conta maria_gamer?'), findsNothing);
    await closeCanApp(tester);
  });

  testWidgets('instalar pelo teclado deixa o foco no "Jogar" do jogo instalado', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.library, isSignedIn: true, windowSize: const Size(1366, 3000));
    final installButton = find.bySemanticsLabel(RegExp(r'^Instalar Corrida Espacial, '));
    expect(installButton, findsOneWidget);

    Focus.of(tester.element(find.descendant(of: installButton, matching: find.text('Instalar')))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleApp(tester);

    expect(find.text('Corrida Espacial instalado. Já dá para jogar.'), findsOneWidget);
    expect(_focusedContext?.findAncestorWidgetOfExactType<CanButton>()?.semanticLabel, 'Jogar Corrida Espacial');
    await closeCanApp(tester);
  });

  testWidgets('desinstalar pede confirmação, começando no "Cancelar"', (tester) async {
    await pumpCanApp(tester, location: AppRoutes.library, isSignedIn: true, windowSize: const Size(1366, 3000));
    await tester.tap(find.bySemanticsLabel('Desinstalar Cidade Livre'));
    await settleApp(tester);

    expect(find.text('Desinstalar Cidade Livre?'), findsOneWidget);
    expect(_focusedContext?.findAncestorWidgetOfExactType<CanButton>()?.label, 'Cancelar');

    await tester.tap(find.text('Desinstalar').last);
    await settleApp(tester);
    expect(find.text('Desinstalar Cidade Livre?'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Instalar Cidade Livre, ')), findsOneWidget);
    await closeCanApp(tester);
  });
}
