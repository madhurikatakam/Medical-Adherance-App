class AppUser {
  final String id;
  final String email;
  final String name;
  final String role; // 'elder' or 'caregiver'
  final String? linkedUserId;
  final String linkingCode;

  AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.linkedUserId,
    required this.linkingCode,
  });

  factory AppUser.fromMap(Map<String, dynamic> data, String documentId) {
    return AppUser(
      id: documentId,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      role: data['role'] ?? 'elder',
      linkedUserId: data['linkedUserId'],
      linkingCode: data['linkingCode'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': role,
      'linkedUserId': linkedUserId,
      'linkingCode': linkingCode,
    };
  }
}
