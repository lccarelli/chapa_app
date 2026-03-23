class Profile {
  final String id;
  final String role; // 'owner' | 'technician'
  final String fullName;
  final String? phone;

  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    this.phone,
  });

  bool get isOwner => role == 'owner';
  bool get isTechnician => role == 'technician';

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id:       json['id'] as String,
        role:     json['role'] as String,
        fullName: json['full_name'] as String,
        phone:    json['phone'] as String?,
      );
}
