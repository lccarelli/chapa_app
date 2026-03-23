class Client {
  final String id;
  final String fullName;
  final String? phone;
  final String? email;
  final String? dni;
  final String? notes;

  const Client({
    required this.id,
    required this.fullName,
    this.phone,
    this.email,
    this.dni,
    this.notes,
  });

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id:       json['id'] as String,
        fullName: json['full_name'] as String,
        phone:    json['phone'] as String?,
        email:    json['email'] as String?,
        dni:      json['dni'] as String?,
        notes:    json['notes'] as String?,
      );

  String get initials {
    final parts = fullName.split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return fullName.substring(0, 2).toUpperCase();
  }
}
