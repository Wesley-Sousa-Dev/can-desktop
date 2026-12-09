import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:can_desktop/domain/entities/account_result.dart';
import 'package:can_desktop/domain/entities/user_profile.dart';
import 'package:can_desktop/domain/repositories/auth_repository.dart';
import 'package:can_desktop/domain/usecases/auth_usecases.dart';
import 'package:can_desktop/presentation/state/session/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _user = UserProfile(
  id: 'u1',
  fullName: 'Maria da Silva',
  nickname: 'maria_gamer',
  birthDate: '2000-05-10',
  address: 'Rua das Flores, 123, Ijuí',
  email: 'maria@exemplo.com',
  createdAt: '2026-12-01T10:00:00.000Z',
);

void main() {
  late _MockAuthRepository authRepository;
  late StreamController<void> expirations;

  setUp(() {
    authRepository = _MockAuthRepository();
    expirations = StreamController<void>.broadcast();
    when(() => authRepository.sessionExpirations).thenAnswer((_) => expirations.stream);
    when(() => authRepository.clearStoredSession()).thenAnswer((_) async => 'token');
    when(() => authRepository.signOutRemotely(any())).thenAnswer((_) async {});
  });

  tearDown(() => expirations.close());

  SessionCubit buildSession() {
    final signIn = SignIn(authRepository);
    return SessionCubit(
      restoreSession: RestoreSession(authRepository),
      signIn: signIn,
      registerAccount: RegisterAccount(authRepository, signIn),
      signOut: SignOut(authRepository),
      updateProfile: UpdateProfile(authRepository),
      deleteAccount: DeleteAccount(authRepository),
      watchSessionExpirations: WatchSessionExpirations(authRepository),
      endLocalSession: EndLocalSession(authRepository),
    );
  }

  blocTest<SessionCubit, SessionState>(
    'sem token guardado, começa fora da conta',
    setUp: () => when(() => authRepository.hasStoredSession).thenReturn(false),
    build: buildSession,
    act: (session) => session.restore(),
    expect: () => [const SessionSignedOut()],
  );

  blocTest<SessionCubit, SessionState>(
    'com token guardado, confirma quem é na API',
    setUp: () {
      when(() => authRepository.hasStoredSession).thenReturn(true);
      when(() => authRepository.getCurrentUser()).thenAnswer((_) async => _user);
    },
    build: buildSession,
    act: (session) => session.restore(),
    expect: () => [const SessionSignedIn(_user)],
  );

  blocTest<SessionCubit, SessionState>(
    'entrar abre a sessão e devolve o sucesso',
    setUp: () => when(
      () => authRepository.signIn(email: 'maria@exemplo.com', password: 'senha1234'),
    ).thenAnswer((_) async => _user),
    build: buildSession,
    act: (session) async {
      final result = await session.signIn(email: ' maria@exemplo.com ', password: 'senha1234');
      expect(result, isA<AccountSuccess>());
    },
    expect: () => [const SessionSignedIn(_user)],
  );

  blocTest<SessionCubit, SessionState>(
    'a API recusar o token (401) encerra a sessão',
    build: buildSession,
    seed: () => const SessionSignedIn(_user),
    act: (_) async {
      expirations.add(null);
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [const SessionSignedOut()],
    verify: (_) => verify(() => authRepository.clearStoredSession()).called(1),
  );
}
