import 'package:cloud_firestore/cloud_firestore.dart';

class Receipt {
  final String id;
  final String companyId;
  final double amount;
  final DateTime receiptDate;
  final String paymentMethod; // "نقدي", "شيك", "تحويل بنكي"
  final String? referenceNumber;
  final String? notes;
  final DateTime createdAt;

  Receipt({
    required this.id,
    required this.companyId,
    required this.amount,
    required this.receiptDate,
    required this.paymentMethod,
    this.referenceNumber,
    this.notes,
    required this.createdAt,
  });

  // Create from Firestore document
  factory Receipt.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Receipt(
      id: doc.id,
      companyId: data['companyId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      receiptDate: (data['receiptDate'] as Timestamp).toDate(),
      paymentMethod: data['paymentMethod'] ?? 'نقدي',
      referenceNumber: data['referenceNumber'],
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'companyId': companyId,
      'amount': amount,
      'receiptDate': Timestamp.fromDate(receiptDate),
      'paymentMethod': paymentMethod,
      'referenceNumber': referenceNumber,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Copy with method
  Receipt copyWith({
    String? id,
    String? companyId,
    double? amount,
    DateTime? receiptDate,
    String? paymentMethod,
    String? referenceNumber,
    String? notes,
    DateTime? createdAt,
  }) {
    return Receipt(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      amount: amount ?? this.amount,
      receiptDate: receiptDate ?? this.receiptDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
