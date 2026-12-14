import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/account_result.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/usecases/auth_usecases.dart';

sealed class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

/// Confirmando na API quem é o dono do token guardado.
final class SessionLoading extends SessionState {
  const SessionLoading();
}

final class SessionSignedOut extends SessionState {
  const SessionSignedOut();
}

final class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.user);

  final UserProfile user;

  @override
  List<Object?> get props => [user];
}

/// Sessão da conta, compartilhada por todas as telas. Carrinho, lista de
/// desejos e biblioteca pertencem à conta: entram junto com ela e saem ao sair.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._restoreSession,
    required this._signIn,
    required this._registerAccount,
    required this._signOut,
    required this._updateProfile,
    required this._deleteAccount,
    required WatchSessionExpirations watchSessionExpirations,
    required this._endLocalSession,
  }) : super(const SessionLoading()) {
    // A API guarda as sessões na memória: se ela reiniciar, o token salvo
    // deixa de valer, e qualquer rota da conta responde 401.
    _expirationSubscription = watchSessionExpirations().listen((_) => _handleSessionExpired());
  }

  final RestoreSession _restoreSession;
  final SignIn _signIn;
  final RegisterAccount _registerAccount;
  final SignOut _signOut;
  final UpdateProfile _updateProfile;
  final DeleteAccount _deleteAccount;
  final EndLocalSession _endLocalSession;
  late final StreamSubscription<void> _expirationSubscription;

  UserProfile? get currentUser => switch (state) {
    SessionSignedIn(:final user) => user,
    _ => null,
  };

  /// Chamado ao abrir o app: confirma a sessão guardada da última vez.
  Future<void> restore() async {
    if (state is! SessionLoading) {
      emit(const SessionLoading());
    }
    final user = await _restoreSession();
    emit(user == null ? const SessionSignedOut() : SessionSignedIn(user));
  }

  Future<AccountResult> signIn({required String email, required String password}) async {
    final result = await _signIn(email: email, password: password);
    if (result case AccountSuccess(:final user)) {
      emit(SessionSignedIn(user));
    }
    return result;
  }

  Future<AccountResult> register(RegistrationData registration) async {
    final result = await _registerAccount(registration);
    if (result case AccountSuccess(:final user)) {
      emit(SessionSignedIn(user));
    }
    return result;
  }

  /// A tela já mostra a pessoa fora da conta, mesmo que a API demore ou falhe.
  Future<void> signOut() async {
    emit(const SessionSignedOut());
    await _signOut();
  }

  Future<AccountResult> updateProfile(ProfileChanges changes) async {
    final user = currentUser;
    if (user == null) {
      return const AccountFailure(status: 401, message: 'Entre na sua conta para continuar.');
    }
    final result = await _updateProfile(user.id, changes);
    if (result case AccountSuccess(:final user)) {
      emit(SessionSignedIn(user));
    }
    return result;
  }

  Future<DeleteAccountResult> deleteAccount() async {
    final user = currentUser;
    if (user == null) {
      return const DeleteAccountResult(isSuccess: false, message: 'Entre na sua conta para continuar.');
    }
    final result = await _deleteAccount(user.id);
    if (result.isSuccess) {
      emit(const SessionSignedOut());
    }
    return result;
  }

  Future<void> _handleSessionExpired() async {
    if (state is SessionSignedOut) {
      return;
    }
    await _endLocalSession();
    emit(const SessionSignedOut());
  }

  @override
  Future<void> close() async {
    await _expirationSubscription.cancel();
    return super.close();
  }
}
