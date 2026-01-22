import 'package:cloud_firestore/cloud_firestore.dart';

class Supply {
  final String id;
  final String companyId;
  final String productId;
  final String? vehicleId;
  final String? vehiclePlateNumber;
  final double quantity;
  final double unitPrice;
  final double totalAmount;
  final DateTime supplyDate;
  final String? notes;
  final DateTime createdAt;

  Supply({
    required this.id,
    required this.companyId,
    required this.productId,
    this.vehicleId,
    this.vehiclePlateNumber,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.supplyDate,
    this.notes,
    required this.createdAt,
  });

  // Create from Firestore document
  factory Supply.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Supply(
      id: doc.id,
      companyId: data['companyId'] ?? '',
      productId: data['productId'] ?? '',
      vehicleId: data['vehicleId'],
      vehiclePlateNumber: data['vehiclePlateNumber'],
      quantity: (data['quantity'] ?? 0).toDouble(),
      unitPrice: (data['unitPrice'] ?? 0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      supplyDate: (data['supplyDate'] as Timestamp).toDate(),
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'companyId': companyId,
      'productId': productId,
      'vehicleId': vehicleId,
      'vehiclePlateNumber': vehiclePlateNumber,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalAmount': totalAmount,
      'supplyDate': Timestamp.fromDate(supplyDate),
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Copy with method
  Supply copyWith({
    String? id,
    String? companyId,
    String? productId,
    String? vehicleId,
    String? vehiclePlateNumber,
    double? quantity,
    double? unitPrice,
    double? totalAmount,
    DateTime? supplyDate,
    String? notes,
    DateTime? createdAt,
  }) {
    return Supply(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      productId: productId ?? this.productId,
      vehicleId: vehicleId ?? this.vehicleId,
      vehiclePlateNumber: vehiclePlateNumber ?? this.vehiclePlateNumber,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      totalAmount: totalAmount ?? this.totalAmount,
      supplyDate: supplyDate ?? this.supplyDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
