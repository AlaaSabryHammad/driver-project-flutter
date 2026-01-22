import 'package:cloud_firestore/cloud_firestore.dart';

class WorkRecord {
  final String? id;
  final String driverId;
  final DateTime date;
  final double overtimeHours;
  final bool hasBreakfast;
  final bool hasLunch;
  final DateTime createdAt;

  WorkRecord({
    this.id,
    required this.driverId,
    required this.date,
    this.overtimeHours = 0.0,
    this.hasBreakfast = false,
    this.hasLunch = false,
    required this.createdAt,
  });

  // Convert WorkRecord to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'driverId': driverId,
      'date': Timestamp.fromDate(date),
      'overtimeHours': overtimeHours,
      'hasBreakfast': hasBreakfast,
      'hasLunch': hasLunch,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Create WorkRecord from Firestore DocumentSnapshot
  factory WorkRecord.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WorkRecord(
      id: doc.id,
      driverId: data['driverId'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      overtimeHours: (data['overtimeHours'] ?? 0.0).toDouble(),
      hasBreakfast: data['hasBreakfast'] ?? false,
      hasLunch: data['hasLunch'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Create a copy of WorkRecord with updated fields
  WorkRecord copyWith({
    String? id,
    String? driverId,
    DateTime? date,
    double? overtimeHours,
    bool? hasBreakfast,
    bool? hasLunch,
    DateTime? createdAt,
  }) {
    return WorkRecord(
      id: id ?? this.id,
      driverId: driverId ?? this.driverId,
      date: date ?? this.date,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      hasBreakfast: hasBreakfast ?? this.hasBreakfast,
      hasLunch: hasLunch ?? this.hasLunch,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
