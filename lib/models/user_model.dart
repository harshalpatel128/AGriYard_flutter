class UserModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String email;
  final String role;
  bool isActive;
  bool isBlocked;

  UserModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.email,
    this.role = 'farmer',
    this.isActive = true,
    this.isBlocked = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'email': email,
      'role': role,
      'isActive': isActive,
      'isBlocked': isBlocked,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? map['uid']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? map['phone']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: map['role']?.toString() ?? 'farmer',
      isActive: map['isActive'] as bool? ?? !(map['isBlocked'] as bool? ?? false),
      isBlocked: map['isBlocked'] as bool? ?? false,
    );
  }
}
