enum JobStatus { pending, assigned, inProgress, completed, paid }

extension JobStatusX on JobStatus {
  String get label {
    switch (this) {
      case JobStatus.pending:    return 'Pendiente';
      case JobStatus.assigned:   return 'Asignado';
      case JobStatus.inProgress: return 'En progreso';
      case JobStatus.completed:  return 'Completado';
      case JobStatus.paid:       return 'Pagado';
    }
  }

  static JobStatus fromString(String s) {
    switch (s) {
      case 'assigned':    return JobStatus.assigned;
      case 'in_progress': return JobStatus.inProgress;
      case 'completed':   return JobStatus.completed;
      case 'paid':        return JobStatus.paid;
      default:            return JobStatus.pending;
    }
  }

  String get value {
    switch (this) {
      case JobStatus.pending:    return 'pending';
      case JobStatus.assigned:   return 'assigned';
      case JobStatus.inProgress: return 'in_progress';
      case JobStatus.completed:  return 'completed';
      case JobStatus.paid:       return 'paid';
    }
  }
}

class Job {
  final String id;
  final String carId;
  final String title;
  final String? description;
  final JobStatus status;
  final double? estimatedPrice;
  final double? finalPrice;
  final DateTime createdAt;
  final DateTime updatedAt;
  // Joins opcionales
  final String? clientName;
  final String? carDisplay;
  final String? technicianName;

  const Job({
    required this.id,
    required this.carId,
    required this.title,
    this.description,
    required this.status,
    this.estimatedPrice,
    this.finalPrice,
    required this.createdAt,
    required this.updatedAt,
    this.clientName,
    this.carDisplay,
    this.technicianName,
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    final car = json['cars'] as Map<String, dynamic>?;
    final client = car?['clients'] as Map<String, dynamic>?;
    final assignments = json['job_assignments'] as List<dynamic>?;
    final assignment = assignments?.isNotEmpty == true
        ? assignments!.first as Map<String, dynamic>?
        : null;
    final techProfile = assignment?['technicians'] as Map<String, dynamic>?;

    return Job(
      id:             json['id'] as String,
      carId:          json['car_id'] as String,
      title:          json['title'] as String,
      description:    json['description'] as String?,
      status:         JobStatusX.fromString(json['status'] as String),
      estimatedPrice: (json['estimated_price'] as num?)?.toDouble(),
      finalPrice:     (json['final_price'] as num?)?.toDouble(),
      createdAt:      DateTime.parse(json['created_at'] as String),
      updatedAt:      DateTime.parse(json['updated_at'] as String),
      clientName:     client?['full_name'] as String?,
      carDisplay:     car != null
          ? '${car['brand']} ${car['model']} (${car['plate']})'
          : null,
      technicianName: techProfile?['full_name'] as String?,
    );
  }
}
