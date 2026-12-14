// Configuração lida na compilação e gravada no executável: quem recebe o app pronto
// não precisa configurar nada. Para testar com a API rodando na própria máquina, passe
// --dart-define=CAN_API_URL=http://localhost:4000/api ao rodar ou gerar o build.
abstract final class AppConfig {
  /// Endereço da Can Games API (repositório can-api) em produção, terminando em /api.
  static const String productionApiUrl = 'https://api-can.arisesystem.com.br/api';

  /// Endereço usado pelo app: o de produção, a não ser que outro seja passado na compilação.
  static const String apiBaseUrl = String.fromEnvironment('CAN_API_URL', defaultValue: productionApiUrl);

  /// Quanto tempo as listas de jogos ficam guardadas antes de pedir de novo à API.
  static const Duration catalogCacheDuration = Duration(minutes: 10);

  /// A rota de jogos junta CheapShark e Steam na hora, então pode demorar.
  static const Duration apiReceiveTimeout = Duration(seconds: 60);
  static const Duration apiConnectTimeout = Duration(seconds: 10);

  static const String appName = 'Can';
}
