class Technician {
  final String id;
  final String fullName;
  final String? phone;
  final String? specialty;
  final double? rate;
  final String? dni;
  final String? cbu;
  final String? bankName;
  final String? notes;
  final bool active;

  const Technician({
    required this.id,
    required this.fullName,
    this.phone,
    this.specialty,
    this.rate,
    this.dni,
    this.cbu,
    this.bankName,
    this.notes,
    this.active = true,
  });

  factory Technician.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    return Technician(
      id:       json['id'] as String,
      fullName: profile?['full_name'] as String? ?? json['full_name'] as String? ?? '',
      phone:    profile?['phone'] as String? ?? json['phone'] as String?,
      specialty: json['specialty'] as String?,
      rate:      (json['rate'] as num?)?.toDouble(),
      dni:       json['dni'] as String?,
      cbu:       json['cbu'] as String?,
      bankName:  json['bank_name'] as String?,
      notes:     json['notes'] as String?,
      active:    json['active'] as bool? ?? true,
    );
  }

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return fullName.isEmpty ? '?' : fullName.substring(0, fullName.length.clamp(0, 2)).toUpperCase();
  }
}
