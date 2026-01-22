import 'package:cloud_firestore/cloud_firestore.dart';

class AccidentReport {
  final String id;
  final String vehicleId;
  final String vehiclePlateNumber;
  final String? driverId;
  final String? driverName;
  final DateTime accidentDate;
  final String location;
  final String description;
  final String severity; // minor, moderate, severe
  final double? estimatedCost;
  final double? actualCost;
  final String status; // reported, under_review, resolved
  final List<String>? imageUrls;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  AccidentReport({
    required this.id,
    required this.vehicleId,
    required this.vehiclePlateNumber,
    this.driverId,
    this.driverName,
    required this.accidentDate,
    required this.location,
    required this.description,
    required this.severity,
    this.estimatedCost,
    this.actualCost,
    required this.status,
    this.imageUrls,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  // Get severity label in Arabic
  String get severityLabel {
    switch (severity) {
      case 'minor':
        return 'بسيط';
      case 'moderate':
        return 'متوسط';
      case 'severe':
        return 'خطير';
      default:
        return severity;
    }
  }

  // Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case 'reported':
        return 'تم الإبلاغ';
      case 'under_review':
        return 'قيد المراجعة';
      case 'resolved':
        return 'تم الحل';
      default:
        return status;
    }
  }

  // Create from Firestore document
  factory AccidentReport.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return AccidentReport(
      id: doc.id,
      vehicleId: data['vehicleId'] ?? '',
      vehiclePlateNumber: data['vehiclePlateNumber'] ?? '',
      driverId: data['driverId'],
      driverName: data['driverName'],
      accidentDate: (data['accidentDate'] as Timestamp).toDate(),
      location: data['location'] ?? '',
      description: data['description'] ?? '',
      severity: data['severity'] ?? 'minor',
      estimatedCost: data['estimatedCost']?.toDouble(),
      actualCost: data['actualCost']?.toDouble(),
      status: data['status'] ?? 'reported',
      imageUrls: data['imageUrls'] != null
          ? List<String>.from(data['imageUrls'])
          : null,
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'vehicleId': vehicleId,
      'vehiclePlateNumber': vehiclePlateNumber,
      'driverId': driverId,
      'driverName': driverName,
      'accidentDate': Timestamp.fromDate(accidentDate),
      'location': location,
      'description': description,
      'severity': severity,
      'estimatedCost': estimatedCost,
      'actualCost': actualCost,
      'status': status,
      'imageUrls': imageUrls,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Copy with method
  AccidentReport copyWith({
    String? id,
    String? vehicleId,
    String? vehiclePlateNumber,
    String? driverId,
    String? driverName,
    DateTime? accidentDate,
    String? location,
    String? description,
    String? severity,
    double? estimatedCost,
    double? actualCost,
    String? status,
    List<String>? imageUrls,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AccidentReport(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      vehiclePlateNumber: vehiclePlateNumber ?? this.vehiclePlateNumber,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      accidentDate: accidentDate ?? this.accidentDate,
      location: location ?? this.location,
      description: description ?? this.description,
      severity: severity ?? this.severity,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      actualCost: actualCost ?? this.actualCost,
      status: status ?? this.status,
      imageUrls: imageUrls ?? this.imageUrls,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
