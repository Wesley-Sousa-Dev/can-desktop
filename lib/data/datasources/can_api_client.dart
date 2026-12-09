import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import 'session_token_store.dart';

enum HttpMethod { get, post, patch, delete }

// Ponto único de acesso à Can Games API, como o "client" tipado do Retrofit
// visto na Aula 5: monta a URL, envia o token quando a rota exige login e
// transforma qualquer falha em um AppException com a mensagem da própria API.
// As requisições são assíncronas (Future), então a interface nunca trava
// esperando a rede.
class CanApiClient {
  CanApiClient(this._tokenStore, {Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;
  final SessionTokenStore _tokenStore;
  final StreamController<void> _unauthorizedController = StreamController<void>.broadcast();

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.apiConnectTimeout,
        receiveTimeout: AppConfig.apiReceiveTimeout,
        headers: const {'Accept': 'application/json'},
        // O status é conferido aqui, para ler a mensagem de erro que a API manda.
        validateStatus: (_) => true,
      ),
    );
  }

  /// Avisa quando a API recusa o token de uma rota da conta (401).
  Stream<void> get unauthorizedResponses => _unauthorizedController.stream;

  /// Faz a requisição e devolve o conteúdo de "data". Respostas 204 devolvem null.
  ///
  /// [authenticated] envia o token salvo; [token] envia um token específico,
  /// como o de uma sessão que acabou de ser encerrada.
  Future<Object?> request(
    String path, {
    HttpMethod method = HttpMethod.get,
    Map<String, String>? query,
    Object? body,
    bool authenticated = false,
    String? token,
  }) async {
    final sessionToken = token ?? (authenticated ? _requireSessionToken() : null);
    final Response<Object?> response;
    try {
      response = await _dio.request<Object?>(
        path,
        queryParameters: query,
        data: body,
        options: Options(
          method: method.name.toUpperCase(),
          headers: {if (sessionToken != null) 'Authorization': 'Bearer $sessionToken'},
        ),
      );
    } on DioException {
      throw const AppException(0, AppException.unreachableMessage);
    }

    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      if (status == 401 && sessionToken != null) {
        _unauthorizedController.add(null);
      }
      throw _toAppException(status, response.data);
    }
    if (status == 204) {
      return null;
    }
    final responseBody = response.data;
    return responseBody is Map<String, Object?> ? responseBody['data'] : null;
  }

  String _requireSessionToken() {
    final token = _tokenStore.token;
    if (token == null) {
      throw const AppException(401, 'Entre na sua conta para continuar.');
    }
    return token;
  }

  // Toda resposta de erro da API traz { error: { message, fields? } }.
  AppException _toAppException(int status, Object? responseBody) {
    final error = responseBody is Map<String, Object?> ? responseBody['error'] : null;
    if (error is! Map<String, Object?>) {
      return AppException(status, AppException.genericServerMessage);
    }
    final message = error['message'];
    final fields = error['fields'];
    return AppException(
      status,
      message is String && message.isNotEmpty ? message : AppException.genericServerMessage,
      fields is Map<String, Object?> ? {for (final MapEntry(:key, :value) in fields.entries) key: '$value'} : const {},
    );
  }
}
