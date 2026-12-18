import 'user.dart';

/// Model sesi autentikasi Sanctum yang disimpan di SQLite tabel `session`.
class Session {
  const Session({
    required this.token,
    required this.user,
    required this.loginAt,
  });

  factory Session.fromMap(Map<String, dynamic> map) {
    return Session(
      token: map['token']?.toString() ?? '',
      user: User.fromMap(map),
      loginAt: map['login_at']?.toString() ?? '',
    );
  }

  final String token;
  final User user;
  final String loginAt;

  Map<String, dynamic> toMap() => {
        'id': 1,
        'token': token,
        'user_id': user.id,
        'name': user.name,
        'email': user.email,
        'role': user.role,
        'login_at': loginAt,
      };
}
