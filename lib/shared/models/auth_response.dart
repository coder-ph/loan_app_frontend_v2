import 'user_model.dart';

class AuthResponse {
  final UserModel user;
  final String token;
  final String expiresIn;

  AuthResponse({
    required this.user,
    required this.token,
    required this.expiresIn,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      user: UserModel.fromJson(json['user']),
      token: json['token'],
      expiresIn: json['expiresIn'],
    );
  }
}