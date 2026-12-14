// Regras de validação das contas. Cada função devolve a mensagem de erro ou
// null quando o valor está certo. A mensagem diz o que corrigir, e não só que
// há um erro (WCAG 3.3.3).

final RegExp _nicknamePattern = RegExp(r'^[A-Za-z0-9_-]{3,20}$');
final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
const int _minimumAge = 13;
const int _minimumPasswordLength = 8;
const int _minimumAddressLength = 10;
const int _oldestAcceptedYear = 1900;

String? validateFullName(String fullName) {
  final trimmedName = fullName.trim();
  if (trimmedName.isEmpty) {
    return 'Informe seu nome completo.';
  }
  if (trimmedName.split(RegExp(r'\s+')).length < 2) {
    return 'Informe nome e sobrenome, separados por espaço.';
  }
  return null;
}

String? validateNickname(String nickname) {
  if (nickname.trim().isEmpty) {
    return 'Escolha um apelido.';
  }
  if (!_nicknamePattern.hasMatch(nickname.trim())) {
    return 'Use de 3 a 20 caracteres: letras sem acento, números, _ ou -.';
  }
  return null;
}

int _calculateAge(int birthYear, int birthMonth, int birthDay, DateTime today) {
  final hasHadBirthdayThisYear = today.month > birthMonth || (today.month == birthMonth && today.day >= birthDay);
  return today.year - birthYear - (hasHadBirthdayThisYear ? 0 : 1);
}

/// Recebe a data em ISO (AAAA-MM-DD). O campo devolve vazio quando falta dia, mês ou ano.
String? validateBirthDate(String birthDate, {DateTime? today}) {
  final dateParts = _isoDatePattern.firstMatch(birthDate);
  if (dateParts == null) {
    return 'Informe sua data de nascimento completa: dia, mês e ano.';
  }
  final year = int.parse(dateParts.group(1)!);
  final month = int.parse(dateParts.group(2)!);
  final day = int.parse(dateParts.group(3)!);
  if (year < _oldestAcceptedYear) {
    return 'Confira o ano de nascimento.';
  }
  final age = _calculateAge(year, month, day, today ?? DateTime.now());
  if (age < 0) {
    return 'A data de nascimento não pode estar no futuro.';
  }
  if (age < _minimumAge) {
    return 'Você precisa ter pelo menos $_minimumAge anos para criar uma conta.';
  }
  return null;
}

String? validateAddress(String address) {
  final trimmedAddress = address.trim();
  if (trimmedAddress.isEmpty) {
    return 'Informe seu endereço.';
  }
  if (trimmedAddress.length < _minimumAddressLength) {
    return 'Informe rua, número e cidade.';
  }
  return null;
}

String? validateEmail(String email) {
  if (email.trim().isEmpty) {
    return 'Informe seu e-mail.';
  }
  if (!_emailPattern.hasMatch(email.trim())) {
    return 'Informe um e-mail válido, como nome@exemplo.com.';
  }
  return null;
}

String? validateNewPassword(String password) {
  if (password.isEmpty) {
    return 'Crie uma senha.';
  }
  if (password.length < _minimumPasswordLength) {
    return 'A senha precisa ter pelo menos $_minimumPasswordLength caracteres.';
  }
  if (!RegExp('[A-Za-z]').hasMatch(password) || !RegExp(r'\d').hasMatch(password)) {
    return 'Use letras e números na senha.';
  }
  return null;
}

String? validateLoginPassword(String password) => password.isEmpty ? 'Informe sua senha.' : null;

const String nicknameTakenMessage = 'Este apelido já está em uso. Escolha outro.';
const String emailTakenMessage = 'Já existe uma conta com este e-mail. Entre com ele ou use outro.';

/// Erros que só a API descobre, prontos para cada campo do formulário. Apelido
/// e e-mail repetidos (409) usam o texto da Can, que diz como resolver.
Map<String, String> describeServerFieldErrors(
  int status,
  Map<String, String> fieldErrors,
  Iterable<String> fieldNames,
) {
  final messages = <String, String>{};
  for (final fieldName in fieldNames) {
    final serverMessage = fieldErrors[fieldName];
    if (serverMessage == null || serverMessage.isEmpty) {
      continue;
    }
    if (status == 409 && fieldName == 'nickname') {
      messages[fieldName] = nicknameTakenMessage;
    } else if (status == 409 && fieldName == 'email') {
      messages[fieldName] = emailTakenMessage;
    } else {
      messages[fieldName] = serverMessage;
    }
  }
  return messages;
}
