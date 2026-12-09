import '../../core/errors/app_exception.dart';
import '../entities/account_result.dart';
import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

// Casos de uso da conta. Cada um corresponde a uma rota da API:
//   RegisterAccount → POST /users        SignIn        → POST /sessions
//   UpdateProfile   → PATCH /users/:id   SignOut       → DELETE /sessions
//   DeleteAccount   → DELETE /users/:id  RestoreSession → GET /users/me

AccountFailure _toFailure(Object error) {
  if (error is AppException) {
    return AccountFailure(status: error.status, message: error.message, fieldErrors: error.fieldErrors);
  }
  return const AccountFailure(status: 0, message: AppException.genericMessage);
}

/// Confirma a sessão guardada da última vez que o app foi aberto.
class RestoreSession {
  const RestoreSession(this._authRepository);

  final AuthRepository _authRepository;

  /// Nulo quando não há sessão válida.
  Future<UserProfile?> call() async {
    if (!_authRepository.hasStoredSession) {
      return null;
    }
    try {
      return await _authRepository.getCurrentUser();
    } on AppException catch (error) {
      // Token recusado: apaga. Servidor fora do ar: guarda o token para a próxima vez.
      if (!error.isUnreachable) {
        await _authRepository.clearStoredSession();
      }
      return null;
    }
  }
}

class SignIn {
  const SignIn(this._authRepository);

  final AuthRepository _authRepository;

  Future<AccountResult> call({required String email, required String password}) async {
    try {
      final user = await _authRepository.signIn(email: email.trim(), password: password);
      return AccountSuccess(user);
    } catch (error) {
      return _toFailure(error);
    }
  }
}

// A API cria a conta sem abrir a sessão. Quem acabou de se cadastrar já entra
// direto, sem precisar digitar a senha de novo.
class RegisterAccount {
  const RegisterAccount(this._authRepository, this._signIn);

  final AuthRepository _authRepository;
  final SignIn _signIn;

  Future<AccountResult> call(RegistrationData registration) async {
    try {
      await _authRepository.register(registration);
    } catch (error) {
      return _toFailure(error);
    }
    return _signIn(email: registration.email, password: registration.password);
  }
}

class SignOut {
  const SignOut(this._authRepository);

  final AuthRepository _authRepository;

  Future<void> call() async {
    // A tela já mostra a pessoa fora da conta, mesmo que a API demore ou falhe.
    final token = await _authRepository.clearStoredSession();
    if (token != null) {
      try {
        await _authRepository.signOutRemotely(token);
      } on AppException {
        // A sessão local já acabou; a da API expira sozinha.
      }
    }
  }
}

class UpdateProfile {
  const UpdateProfile(this._authRepository);

  final AuthRepository _authRepository;

  Future<AccountResult> call(String userId, ProfileChanges changes) async {
    try {
      return AccountSuccess(await _authRepository.updateProfile(userId, changes));
    } catch (error) {
      return _toFailure(error);
    }
  }
}

class DeleteAccountResult {
  const DeleteAccountResult({required this.isSuccess, this.message = ''});

  final bool isSuccess;
  final String message;
}

class DeleteAccount {
  const DeleteAccount(this._authRepository);

  final AuthRepository _authRepository;

  Future<DeleteAccountResult> call(String userId) async {
    try {
      await _authRepository.deleteAccount(userId);
      await _authRepository.clearStoredSession();
      return const DeleteAccountResult(isSuccess: true);
    } catch (error) {
      return DeleteAccountResult(isSuccess: false, message: AppException.describe(error));
    }
  }
}

/// A API guarda as sessões na memória: se ela reiniciar, o token salvo deixa de valer.
class WatchSessionExpirations {
  const WatchSessionExpirations(this._authRepository);

  final AuthRepository _authRepository;

  Stream<void> call() => _authRepository.sessionExpirations;
}

/// Apaga o token local sem falar com a API, quando ela já o recusou.
class EndLocalSession {
  const EndLocalSession(this._authRepository);

  final AuthRepository _authRepository;

  Future<void> call() async {
    await _authRepository.clearStoredSession();
  }
}
