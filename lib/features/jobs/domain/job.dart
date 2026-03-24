// ─── Estado del trabajo ───────────────────────────────────────────────────────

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

  String get value {
    switch (this) {
      case JobStatus.pending:    return 'pending';
      case JobStatus.assigned:   return 'assigned';
      case JobStatus.inProgress: return 'in_progress';
      case JobStatus.completed:  return 'completed';
      case JobStatus.paid:       return 'paid';
    }
  }

  static JobStatus fromString(String raw) {
    switch (raw) {
      case 'assigned':    return JobStatus.assigned;
      case 'in_progress': return JobStatus.inProgress;
      case 'completed':   return JobStatus.completed;
      case 'paid':        return JobStatus.paid;
      default:            return JobStatus.pending;
    }
  }
}

// ─── Tipo de trabajo ──────────────────────────────────────────────────────────

enum WorkType { chapa, pintura, chapaYPintura, vidrios, detailing, otro }

extension WorkTypeX on WorkType {
  String get label {
    switch (this) {
      case WorkType.chapa:        return 'Chapa';
      case WorkType.pintura:      return 'Pintura';
      case WorkType.chapaYPintura: return 'Chapa y pintura';
      case WorkType.vidrios:      return 'Vidrios';
      case WorkType.detailing:    return 'Detailing';
      case WorkType.otro:         return 'Otro';
    }
  }

  String get value {
    switch (this) {
      case WorkType.chapa:        return 'chapa';
      case WorkType.pintura:      return 'pintura';
      case WorkType.chapaYPintura: return 'chapa_y_pintura';
      case WorkType.vidrios:      return 'vidrios';
      case WorkType.detailing:    return 'detailing';
      case WorkType.otro:         return 'otro';
    }
  }

  static WorkType? fromString(String? raw) {
    switch (raw) {
      case 'chapa':          return WorkType.chapa;
      case 'pintura':        return WorkType.pintura;
      case 'chapa_y_pintura': return WorkType.chapaYPintura;
      case 'vidrios':        return WorkType.vidrios;
      case 'detailing':      return WorkType.detailing;
      case 'otro':           return WorkType.otro;
      default:               return null;
    }
  }
}

// ─── Zonas del vehículo ───────────────────────────────────────────────────────

/// Partes del vehículo que pueden ser afectadas en un trabajo de chapa y pintura.
enum VehicleZone {
  paragolpesDelantero,
  paragolpesTrasero,
  capo,
  techo,
  maletero,
  puertaDelanteraIzquierda,
  puertaDelanteraDerecha,
  puertaTraseraIzquierda,
  puertaTraseraDerecha,
  guardabarroDelanteroIzquierdo,
  guardabarroDelanteroDerecho,
  guardabarroTraseroIzquierdo,
  guardabarroTraseroDerecho,
  lateralIzquierdo,
  lateralDerecho,
  parabrisas,
  luneta,
  ventanillas,
}

extension VehicleZoneX on VehicleZone {
  String get label {
    switch (this) {
      case VehicleZone.paragolpesDelantero:         return 'Paragolpes delantero';
      case VehicleZone.paragolpesTrasero:           return 'Paragolpes trasero';
      case VehicleZone.capo:                        return 'Capot';
      case VehicleZone.techo:                       return 'Techo';
      case VehicleZone.maletero:                    return 'Maletero';
      case VehicleZone.puertaDelanteraIzquierda:    return 'Puerta delantera izq.';
      case VehicleZone.puertaDelanteraDerecha:      return 'Puerta delantera der.';
      case VehicleZone.puertaTraseraIzquierda:      return 'Puerta trasera izq.';
      case VehicleZone.puertaTraseraDerecha:        return 'Puerta trasera der.';
      case VehicleZone.guardabarroDelanteroIzquierdo: return 'Guardabarro del. izq.';
      case VehicleZone.guardabarroDelanteroDerecho:   return 'Guardabarro del. der.';
      case VehicleZone.guardabarroTraseroIzquierdo:   return 'Guardabarro tras. izq.';
      case VehicleZone.guardabarroTraseroDerecho:     return 'Guardabarro tras. der.';
      case VehicleZone.lateralIzquierdo:            return 'Lateral izquierdo';
      case VehicleZone.lateralDerecho:              return 'Lateral derecho';
      case VehicleZone.parabrisas:                  return 'Parabrisas';
      case VehicleZone.luneta:                      return 'Luneta';
      case VehicleZone.ventanillas:                 return 'Ventanillas';
    }
  }

  String get value => name; // usa el nombre del enum como clave en la DB

  static VehicleZone? fromString(String raw) {
    try {
      return VehicleZone.values.firstWhere((z) => z.value == raw);
    } catch (_) {
      return null;
    }
  }
}

// ─── Prioridad ────────────────────────────────────────────────────────────────

enum JobPriority { normal, urgente }

extension JobPriorityX on JobPriority {
  String get label => this == JobPriority.urgente ? 'Urgente' : 'Normal';
  String get value => this == JobPriority.urgente ? 'urgente' : 'normal';

  static JobPriority fromString(String? raw) =>
      raw == 'urgente' ? JobPriority.urgente : JobPriority.normal;
}

// ─── Modelo principal ─────────────────────────────────────────────────────────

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

  // Ficha de cita y tipo de trabajo
  final DateTime? appointmentAt;
  final WorkType? workType;
  final List<VehicleZone> affectedZones;
  final bool isInsuranceClaim;
  final JobPriority priority;
  final DateTime? estimatedDelivery;

  // Datos de relaciones (cargados via join)
  final String? clientName;
  final String? vehicleDisplay;   // "Toyota Corolla (ABC123)"
  final String? assignedTechnicianName;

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
    this.appointmentAt,
    this.workType,
    this.affectedZones = const [],
    this.isInsuranceClaim = false,
    this.priority = JobPriority.normal,
    this.estimatedDelivery,
    this.clientName,
    this.vehicleDisplay,
    this.assignedTechnicianName,
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    // Relación: trabajo → auto → cliente
    final vehicleData = json['cars'] as Map<String, dynamic>?;
    final clientData  = vehicleData?['clients'] as Map<String, dynamic>?;

    // Relación: trabajo → asignaciones → técnico → perfil
    final rawAssignments    = json['job_assignments'] as List<dynamic>?;
    final firstAssignment   = rawAssignments?.isNotEmpty == true
        ? rawAssignments!.first as Map<String, dynamic>?
        : null;
    final assignedTechnician        = firstAssignment?['technicians'] as Map<String, dynamic>?;
    final assignedTechnicianProfile = assignedTechnician?['profiles'] as Map<String, dynamic>?;

    // Zonas afectadas: array de strings en la DB → lista de VehicleZone
    final rawZones = json['affected_zones'] as List<dynamic>?;
    final affectedZones = rawZones
        ?.map((z) => VehicleZoneX.fromString(z as String))
        .whereType<VehicleZone>()
        .toList() ?? [];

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

      appointmentAt:     json['appointment_at'] != null
          ? DateTime.parse(json['appointment_at'] as String)
          : null,
      workType:          WorkTypeX.fromString(json['work_type'] as String?),
      affectedZones:     affectedZones,
      isInsuranceClaim:  json['is_insurance_claim'] as bool? ?? false,
      priority:          JobPriorityX.fromString(json['priority'] as String?),
      estimatedDelivery: json['estimated_delivery'] != null
          ? DateTime.parse(json['estimated_delivery'] as String)
          : null,

      clientName:              clientData?['full_name'] as String?,
      vehicleDisplay:          vehicleData != null
          ? '${vehicleData['brand']} ${vehicleData['model']} (${vehicleData['plate']})'
          : null,
      assignedTechnicianName:  assignedTechnicianProfile?['full_name'] as String?,
    );
  }
}
