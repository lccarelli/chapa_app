class Car {
  final String id;
  final String clientId;
  final String plate;
  final String brand;
  final String model;
  final int? year;
  final String? color;
  final String? notes;

  const Car({
    required this.id,
    required this.clientId,
    required this.plate,
    required this.brand,
    required this.model,
    this.year,
    this.color,
    this.notes,
  });

  factory Car.fromJson(Map<String, dynamic> json) => Car(
        id:       json['id'] as String,
        clientId: json['client_id'] as String,
        plate:    json['plate'] as String,
        brand:    json['brand'] as String,
        model:    json['model'] as String,
        year:     json['year'] as int?,
        color:    json['color'] as String?,
        notes:    json['notes'] as String?,
      );

  String get display => '$brand $model ($plate)';
}
