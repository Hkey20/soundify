class UserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final map = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;
    return UserModel(
      id: (map['id'] ?? map['_id'] ?? '').toString(),
      name: (map['name'] ?? map['full_name'] ?? map['username'] ?? 'کاربر Soundify')
          .toString(),
      email: (map['email'] ?? '').toString(),
      avatarUrl: (map['avatar_url'] ?? map['avatar'] ?? map['avatarUrl'])
          ?.toString(),
    );
  }
}
