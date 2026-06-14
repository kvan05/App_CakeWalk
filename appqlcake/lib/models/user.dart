class AppUser {
  final int id;
  final String? fullName;
  final String email;
  final String? phone;

  AppUser({
    required this.id,
    this.fullName,
    required this.email,
    this.phone,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] ?? 0,
      fullName: json['fullName'],
      email: json['email'] ?? '',
      phone: json['phone'],
    );
  }

  String get displayName => fullName ?? email;
}
