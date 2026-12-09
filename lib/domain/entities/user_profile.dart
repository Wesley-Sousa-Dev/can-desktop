import 'package:equatable/equatable.dart';

/// Dados públicos da conta: nunca incluem a senha.
class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.nickname,
    required this.birthDate,
    required this.address,
    required this.email,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String nickname;

  /// Data no formato ISO (AAAA-MM-DD).
  final String birthDate;
  final String address;
  final String email;

  /// Data e hora de criação da conta, em ISO.
  final String createdAt;

  @override
  List<Object?> get props => [id, fullName, nickname, birthDate, address, email, createdAt];
}

/// Corpo do cadastro (equivale a POST /users).
class RegistrationData extends Equatable {
  const RegistrationData({
    required this.fullName,
    required this.nickname,
    required this.birthDate,
    required this.address,
    required this.email,
    required this.password,
  });

  final String fullName;
  final String nickname;
  final String birthDate;
  final String address;
  final String email;
  final String password;

  @override
  List<Object?> get props => [fullName, nickname, birthDate, address, email];
}

/// Campos que o perfil permite editar (equivale a PATCH /users/:id).
class ProfileChanges extends Equatable {
  const ProfileChanges({required this.fullName, required this.nickname, required this.address, required this.email});

  final String fullName;
  final String nickname;
  final String address;
  final String email;

  @override
  List<Object?> get props => [fullName, nickname, address, email];
}
