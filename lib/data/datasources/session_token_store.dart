import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onde o token JWT da sessão fica guardado entre uma abertura e outra do app.
abstract interface class SessionTokenStorage {
  Future<String?> read();

  Future<void> write(String? token);
}

/// No Windows, o flutter_secure_storage cifra o token com a DPAPI do sistema,
/// ligada à conta do usuário: outro usuário da máquina não consegue lê-lo.
/// É a "segurança local" que um app desktop permite, e o localStorage do
/// navegador não.
class SecureSessionTokenStorage implements SessionTokenStorage {
  SecureSessionTokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const String _storageKey = 'can:session-token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _storageKey);
    } catch (_) {
      // Armazenamento ilegível (ex.: perfil do Windows trocado): ninguém conectado.
      return null;
    }
  }

  @override
  Future<void> write(String? token) async {
    try {
      if (token == null) {
        await _storage.delete(key: _storageKey);
      } else {
        await _storage.write(key: _storageKey, value: token);
      }
    } catch (_) {
      // Sem armazenamento, a sessão vale só enquanto o app estiver aberto.
    }
  }
}

/// Mantém o token na memória para as requisições não esperarem o disco a cada
/// chamada, e grava cada mudança no armazenamento seguro.
class SessionTokenStore {
  SessionTokenStore(this._storage);

  final SessionTokenStorage _storage;
  String? _token;

  String? get token => _token;

  /// Lê o token salvo. Chamado uma vez, ao abrir o app.
  Future<void> load() async {
    _token = await _storage.read();
  }

  Future<void> save(String? token) async {
    _token = token;
    await _storage.write(token);
  }
}
