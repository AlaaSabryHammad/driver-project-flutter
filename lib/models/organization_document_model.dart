import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationDocument {
  final String? id;
  final String name;
  final String? description;
  final String? fileUrl;
  final String? fileName;
  final DateTime? expiryDate;
  final DateTime? uploadedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  OrganizationDocument({
    this.id,
    required this.name,
    this.description,
    this.fileUrl,
    this.fileName,
    this.expiryDate,
    this.uploadedAt,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'fileUrl': fileUrl,
      'fileName': fileName,
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'uploadedAt': uploadedAt != null ? Timestamp.fromDate(uploadedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory OrganizationDocument.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return OrganizationDocument(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'],
      fileUrl: data['fileUrl'],
      fileName: data['fileName'],
      expiryDate: (data['expiryDate'] as Timestamp?)?.toDate(),
      uploadedAt: (data['uploadedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  OrganizationDocument copyWith({
    String? id,
    String? name,
    String? description,
    String? fileUrl,
    String? fileName,
    DateTime? expiryDate,
    DateTime? uploadedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OrganizationDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      expiryDate: expiryDate ?? this.expiryDate,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isExpired {
    if (expiryDate == null) return false;
    return expiryDate!.isBefore(DateTime.now());
  }

  bool get isExpiringSoon {
    if (expiryDate == null) return false;
    final daysUntilExpiry = expiryDate!.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 30 && daysUntilExpiry > 0;
  }

  bool get isExpiringVerySoon {
    if (expiryDate == null) return false;
    final daysUntilExpiry = expiryDate!.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 7 && daysUntilExpiry > 0;
  }

  int? get daysUntilExpiry {
    if (expiryDate == null) return null;
    return expiryDate!.difference(DateTime.now()).inDays;
  }

  bool get hasFile => fileUrl != null && fileUrl!.isNotEmpty;

  String get statusText {
    if (!hasFile) return 'غير مرفوع';
    if (expiryDate == null) return 'مرفوع';
    if (isExpired) return 'منتهي';
    if (isExpiringVerySoon) return 'ينتهي قريباً جداً';
    if (isExpiringSoon) return 'ينتهي قريباً';
    return 'ساري';
  }
}
