import 'package:can_desktop/domain/rules/account_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nome completo precisa de nome e sobrenome', () {
    expect(validateFullName(''), 'Informe seu nome completo.');
    expect(validateFullName('Maria'), 'Informe nome e sobrenome, separados por espaço.');
    expect(validateFullName('Maria da Silva'), isNull);
  });

  test('apelido aceita de 3 a 20 letras sem acento, números, _ ou -', () {
    expect(validateNickname('ab'), isNotNull);
    expect(validateNickname('joão'), isNotNull);
    expect(validateNickname('maria_gamer-1'), isNull);
  });

  group('data de nascimento', () {
    final today = DateTime(2026, 12, 8);

    test('precisa estar completa', () {
      expect(validateBirthDate('', today: today), 'Informe sua data de nascimento completa: dia, mês e ano.');
    });

    test('não pode estar no futuro', () {
      expect(validateBirthDate('2027-01-01', today: today), 'A data de nascimento não pode estar no futuro.');
    });

    test('exige pelo menos 13 anos, contando o aniversário', () {
      expect(validateBirthDate('2013-12-09', today: today), isNotNull);
      expect(validateBirthDate('2013-12-08', today: today), isNull);
    });
  });

  test('endereço precisa de rua, número e cidade', () {
    expect(validateAddress('Rua 1'), 'Informe rua, número e cidade.');
    expect(validateAddress('Rua das Flores, 123, Ijuí'), isNull);
  });

  test('senha nova precisa de 8 caracteres com letras e números', () {
    expect(validateNewPassword('abc'), 'A senha precisa ter pelo menos 8 caracteres.');
    expect(validateNewPassword('abcdefgh'), 'Use letras e números na senha.');
    expect(validateNewPassword('senha1234'), isNull);
  });

  test('apelido e e-mail repetidos (409) usam o texto da Can', () {
    final messages = describeServerFieldErrors(
      409,
      {'nickname': 'Nickname taken', 'email': 'Email taken'},
      ['nickname', 'email', 'address'],
    );
    expect(messages, {'nickname': nicknameTakenMessage, 'email': emailTakenMessage});
  });
}
