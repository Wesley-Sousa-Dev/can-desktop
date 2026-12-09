import '../../core/errors/app_exception.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/can_api_client.dart';
import '../datasources/session_token_store.dart';
import '../mappers/api_mappers.dart';
import '../models/api_models.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._apiClient, this._tokenStore);

  final CanApiClient _apiClient;
  final SessionTokenStore _tokenStore;

  @override
  bool get hasStoredSession => _tokenStore.token != null;

  @override
  Stream<void> get sessionExpirations => _apiClient.unauthorizedResponses;

  UserProfile _readUser(Object? data) {
    if (data is! JsonMap) {
      throw const AppException(500, AppException.genericServerMessage);
    }
    return toUserProfile(data);
  }

  @override
  Future<UserProfile> getCurrentUser() async {
    return _readUser(await _apiClient.request('/users/me', authenticated: true));
  }

  @override
  Future<UserProfile> signIn({required String email, required String password}) async {
    final data = await _apiClient.request(
      '/sessions',
      method: HttpMethod.post,
      body: {'email': email, 'password': password},
    );
    if (data is! JsonMap) {
      throw const AppException(500, AppException.genericServerMessage);
    }
    await _tokenStore.save(readString(data, 'token'));
    return _readUser(data['user']);
  }

  @override
  Future<UserProfile> register(RegistrationData registration) async {
    final data = await _apiClient.request(
      '/users',
      method: HttpMethod.post,
      body: {
        'fullName': registration.fullName,
        'nickname': registration.nickname,
        'birthDate': registration.birthDate,
        'address': registration.address,
        'email': registration.email,
        'password': registration.password,
      },
    );
    return _readUser(data);
  }

  @override
  Future<void> signOutRemotely(String token) async {
    await _apiClient.request('/sessions', method: HttpMethod.delete, token: token);
  }

  @override
  Future<String?> clearStoredSession() async {
    final previousToken = _tokenStore.token;
    await _tokenStore.save(null);
    return previousToken;
  }

  @override
  Future<UserProfile> updateProfile(String userId, ProfileChanges changes) async {
    final data = await _apiClient.request(
      '/users/${Uri.encodeComponent(userId)}',
      method: HttpMethod.patch,
      authenticated: true,
      body: {
        'fullName': changes.fullName,
        'nickname': changes.nickname,
        'address': changes.address,
        'email': changes.email,
      },
    );
    return _readUser(data);
  }

  @override
  Future<void> deleteAccount(String userId) async {
    await _apiClient.request('/users/${Uri.encodeComponent(userId)}', method: HttpMethod.delete, authenticated: true);
  }
}
