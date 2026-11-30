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

  factory UserModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    String name = (map['name'] ?? map['displayName'] ?? map['fullName'] ?? map['FullName'])?.toString() ?? '';
    final String first = (map['firstName'] ?? map['FirstName'])?.toString() ?? '';
    final String last = (map['lastName'] ?? map['LastName'])?.toString() ?? '';
    if (name.isEmpty && (first.isNotEmpty || last.isNotEmpty)) {
      name = '$first $last'.trim();
    }
    final email = (map['email'] ?? map['Email'] ?? map['userEmail'] ?? map['mail'])?.toString() ?? '';
    if (name.isEmpty && email.isNotEmpty) {
      name = email.split('@').first;
    }
    if (name.isEmpty) {
      name = 'User';
    }

    final phone = (map['phone'] ?? map['phoneNumber'] ?? map['Phone'] ?? map['PhoneNumber'] ?? map['mobile'] ?? map['Mobile'] ?? map['contact'])?.toString() ?? '';

    return UserModel(
      id: docId ?? map['id']?.toString() ?? map['uid']?.toString() ?? '',
      name: name,
      phoneNumber: phone,
      email: email,
      role: (map['role'] ?? map['Role'])?.toString() ?? 'farmer',
      isActive: (map['isActive'] ?? map['IsActive'] ?? map['status'] == 'active') as bool? ?? !(map['isBlocked'] as bool? ?? false),
      isBlocked: (map['isBlocked'] ?? map['IsBlocked'] ?? map['status'] == 'blocked') as bool? ?? false,
    );
  }
}
