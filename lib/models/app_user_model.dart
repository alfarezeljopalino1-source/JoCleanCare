enum UserRole {
  customer,
  cleaner,
  admin,
}

class AppUser {
  /// Satu-satunya email yang berhak masuk ke Portal Admin.
  static const String primaryAdminEmail = 'alfarezeljopalino1@gmail.com';

  static bool isAdminEmail(String? email) {
    if (email == null) return false;
    return email.trim().toLowerCase() == primaryAdminEmail;
  }

  static UserRole resolveRoleForEmail(
    String? email, {
    UserRole requestedRole = UserRole.customer,
  }) {
    if (isAdminEmail(email)) return UserRole.admin;
    // Selain email admin utama, role admin selalu diturunkan ke customer.
    return requestedRole == UserRole.admin ? UserRole.customer : requestedRole;
  }

  final String uid;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? city;
  final UserRole role;
  final String? photoUrl;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phoneNumber,
    this.city,
    this.role = UserRole.customer,
    this.photoUrl,
    required this.createdAt,
  });

  AppUser copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? city,
    UserRole? role,
    String? photoUrl,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      city: city ?? this.city,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'city': city,
      'role': role.name,
      'photoUrl': photoUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map, String id) {
    final email = map['email'] as String? ?? '';
    UserRole parsedRole = UserRole.customer;
    final roleStr = map['role'] as String?;
    if (roleStr == 'admin') {
      parsedRole = UserRole.admin;
    } else if (roleStr == 'cleaner') {
      parsedRole = UserRole.cleaner;
    }
    parsedRole = resolveRoleForEmail(email, requestedRole: parsedRole);

    return AppUser(
      uid: id,
      fullName: map['fullName'] as String? ?? 'Pengguna JoClean',
      email: email,
      phoneNumber: map['phoneNumber'] as String?,
      city: map['city'] as String?,
      role: parsedRole,
      photoUrl: map['photoUrl'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
