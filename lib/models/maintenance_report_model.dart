class MaintenanceReport {
  final String? id;
  final String vehicleId;
  final String description;
  final double cost;
  final DateTime date;
  final String? notes;
  final DateTime createdAt;

  MaintenanceReport({
    this.id,
    required this.vehicleId,
    required this.description,
    required this.cost,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'vehicleId': vehicleId,
      'description': description,
      'cost': cost,
      'date': date.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MaintenanceReport.fromFirestore(dynamic doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return MaintenanceReport(
      id: doc.id,
      vehicleId: data['vehicleId'] ?? '',
      description: data['description'] ?? '',
      cost: (data['cost'] ?? 0).toDouble(),
      date: DateTime.parse(data['date']),
      notes: data['notes'],
      createdAt: DateTime.parse(data['createdAt']),
    );
  }

  // Copy with method
  MaintenanceReport copyWith({
    String? id,
    String? vehicleId,
    String? description,
    double? cost,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
  }) {
    return MaintenanceReport(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      description: description ?? this.description,
      cost: cost ?? this.cost,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
