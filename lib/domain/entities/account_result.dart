import 'user_profile.dart';

/// Resultado das ações da conta (entrar, cadastrar, editar). Uma falha traz o
/// motivo pronto para o formulário mostrar, sem lançar exceção.
sealed class AccountResult {
  const AccountResult();
}

class AccountSuccess extends AccountResult {
  const AccountSuccess(this.user);

  final UserProfile user;
}

class AccountFailure extends AccountResult {
  const AccountFailure({required this.status, required this.message, this.fieldErrors = const {}});

  /// Código HTTP da falha: 401 é e-mail ou senha errados; 0 é servidor fora do ar.
  final int status;
  final String message;

  /// Erros que a API apontou em cada campo, como apelido já usado.
  final Map<String, String> fieldErrors;
}
