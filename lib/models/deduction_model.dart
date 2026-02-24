import 'package:cloud_firestore/cloud_firestore.dart';

class Deduction {
  final String? id;
  final String driverId;
  final DateTime date;
  final double amount;
  final String type;
  final DateTime createdAt;

  Deduction({
    this.id,
    required this.driverId,
    required this.date,
    required this.amount,
    required this.type,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'driverId': driverId,
      'date': Timestamp.fromDate(date),
      'amount': amount,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Deduction.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Deduction(
      id: doc.id,
      driverId: data['driverId'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: data['type'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Deduction copyWith({
    String? id,
    String? driverId,
    DateTime? date,
    double? amount,
    String? type,
    DateTime? createdAt,
  }) {
    return Deduction(
      id: id ?? this.id,
      driverId: driverId ?? this.driverId,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
