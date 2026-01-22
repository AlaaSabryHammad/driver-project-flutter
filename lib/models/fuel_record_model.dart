import 'package:cloud_firestore/cloud_firestore.dart';

class FuelRecord {
  final String id;
  final String vehicleId;
  final String vehiclePlateNumber;
  final double quantity; // الكمية بالليتر
  final double amount; // المبلغ
  final DateTime date;
  final String? notes;
  final DateTime createdAt;

  FuelRecord({
    required this.id,
    required this.vehicleId,
    required this.vehiclePlateNumber,
    required this.quantity,
    required this.amount,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  // حساب سعر الليتر
  double get pricePerLiter => quantity > 0 ? amount / quantity : 0;

  // Create from Firestore document
  factory FuelRecord.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return FuelRecord(
      id: doc.id,
      vehicleId: data['vehicleId'] ?? '',
      vehiclePlateNumber: data['vehiclePlateNumber'] ?? '',
      quantity: (data['quantity'] ?? 0).toDouble(),
      amount: (data['amount'] ?? 0).toDouble(),
      date: (data['date'] as Timestamp).toDate(),
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'vehicleId': vehicleId,
      'vehiclePlateNumber': vehiclePlateNumber,
      'quantity': quantity,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Copy with method
  FuelRecord copyWith({
    String? id,
    String? vehicleId,
    String? vehiclePlateNumber,
    double? quantity,
    double? amount,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
  }) {
    return FuelRecord(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      vehiclePlateNumber: vehiclePlateNumber ?? this.vehiclePlateNumber,
      quantity: quantity ?? this.quantity,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
