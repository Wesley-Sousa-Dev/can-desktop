/// Falha de comunicação com a Can Games API, já com uma mensagem pronta para
/// a pessoa ler. Os repositórios do domínio lançam só este tipo de erro, então
/// a apresentação nunca precisa conhecer o Dio nem os códigos da API.
class AppException implements Exception {
  const AppException(this.status, this.message, [this.fieldErrors = const {}]);

  /// Código HTTP da resposta. Zero quando a API nem respondeu (fora do ar ou sem internet).
  final int status;
  final String message;

  /// Erros por campo, quando a API valida um formulário.
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => status == 401;
  bool get isNotFound => status == 404;
  bool get isUnreachable => status == 0;

  static const String unreachableMessage =
      'Não foi possível falar com o servidor da Can. Confira sua conexão e tente de novo.';
  static const String genericServerMessage = 'Algo deu errado no servidor. Tente de novo.';
  static const String genericMessage = 'Algo deu errado. Tente de novo.';

  /// Mensagem para mostrar quando a falha pode não ser um AppException.
  static String describe(Object error, {String fallback = genericMessage}) {
    return error is AppException ? error.message : fallback;
  }

  @override
  String toString() => 'AppException($status): $message';
}
