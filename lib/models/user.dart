/// Model pengguna AgriSense (role: `admin` atau `petani`).
class User {
  const User({
    required this.id,
    required this.name,
    this.email = '',
    this.role = 'petani',
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: _asInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'petani',
    );
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: _asInt(map['user_id'] ?? map['id']) ?? 0,
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: map['role']?.toString() ?? 'petani',
    );
  }

  final int id;
  final String name;
  final String email;
  final String role;

  bool get isAdmin => role.toLowerCase() == 'admin';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };

  Map<String, dynamic> toMap() => toJson();

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }
}
