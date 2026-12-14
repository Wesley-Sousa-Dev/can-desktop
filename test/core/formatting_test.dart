import 'package:can_desktop/core/formatting/date_format.dart';
import 'package:can_desktop/core/formatting/text_format.dart';
import 'package:can_desktop/core/navigation/safe_redirect.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('textos', () {
    test('tamanho de download como o Windows mostra', () {
      expect(formatFileSize(512), '512 bytes');
      expect(formatFileSize(2048), '2 KB');
      expect(formatFileSize(123456789), '117,7 MB');
      expect(formatFileSize(3 * 1024 * 1024 * 1024), '3 GB');
    });

    test('junta itens como em uma frase', () {
      expect(formatConjunctionList(['A']), 'A');
      expect(formatConjunctionList(['A', 'B', 'C']), 'A, B e C');
    });

    test('ignora acentos e maiúsculas na busca', () {
      expect(normalizeForSearch('  Órbita AÇÃO '), 'orbita acao');
    });

    test('ordem alfabética em português não separa letras acentuadas', () {
      final names = ['Zebra', 'Ágata', 'Banana']..sort(compareInPortuguese);
      expect(names, ['Ágata', 'Banana', 'Zebra']);
    });

    test('contagens com separador de milhar', () {
      expect(formatCount(13261), '13.261');
      expect(formatCount(7), '7');
    });

    test('iniciais do primeiro e do último nome', () {
      expect(getInitials('Maria da Silva'), 'MS');
      expect(getInitials(''), '?');
    });
  });

  group('datas', () {
    test('data sem horário não volta um dia no fuso do Brasil', () {
      expect(formatLongDate('2000-05-10'), '10 de maio de 2000');
      expect(formatShortDate('2011-08-02'), '2 de ago. de 2011');
    });

    test('última semana aparece como data relativa', () {
      final now = DateTime(2026, 12, 8, 1);
      expect(formatRelativeLocalDate(DateTime(2026, 12, 8, 0, 30).toIso8601String(), now: now), 'hoje');
      expect(formatRelativeLocalDate(DateTime(2026, 12, 7, 23).toIso8601String(), now: now), 'ontem');
      expect(formatRelativeLocalDate(DateTime(2026, 12, 6, 10).toIso8601String(), now: now), 'anteontem');
      expect(formatRelativeLocalDate(DateTime(2026, 12, 4, 10).toIso8601String(), now: now), 'há 4 dias');
    });

    test('a data do formulário vira ISO, e datas impossíveis ficam vazias', () {
      expect(brazilianDateToIso('10/05/2000'), '2000-05-10');
      expect(brazilianDateToIso('31/02/2000'), '');
      expect(brazilianDateToIso('10/05'), '');
    });
  });

  group('retorno depois do login', () {
    test('só aceita telas da própria Can', () {
      expect(getSafeRedirectPath('/checkout'), '/checkout');
      expect(getSafeRedirectPath('//site.com'), isNull);
      expect(getSafeRedirectPath('https://site.com'), isNull);
    });

    test('monta o endereço com o retorno codificado', () {
      expect(withRedirect('/login', '/checkout'), '/login?redirectTo=%2Fcheckout');
    });
  });
}
