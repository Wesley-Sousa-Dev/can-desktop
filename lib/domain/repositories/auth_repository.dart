import '../entities/user_profile.dart';

/// Conta e sessão. As implementações lançam AppException quando a API recusa.
abstract interface class AuthRepository {
  /// Se há um token guardado de uma visita anterior.
  bool get hasStoredSession;

  /// Avisa quando a API recusa o token de uma rota da conta (sessão expirada).
  Stream<void> get sessionExpirations;

  /// Confirma na API quem é o dono do token guardado (GET /users/me).
  Future<UserProfile> getCurrentUser();

  /// Abre a sessão (POST /sessions) e guarda o token.
  Future<UserProfile> signIn({required String email, required String password});

  /// Cria a conta (POST /users). Não abre a sessão.
  Future<UserProfile> register(RegistrationData registration);

  /// Encerra a sessão na API (DELETE /sessions). O token local já deve ter sido apagado.
  Future<void> signOutRemotely(String token);

  /// Apaga o token guardado e devolve o que estava lá.
  Future<String?> clearStoredSession();

  Future<UserProfile> updateProfile(String userId, ProfileChanges changes);

  /// Apaga a conta e tudo o que é dela na API: carrinho, desejos, biblioteca e pedidos.
  Future<void> deleteAccount(String userId);
}
