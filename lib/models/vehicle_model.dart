import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentInfo {
  final String? fileUrl;
  final String? fileName;
  final DateTime? expiryDate;
  final DateTime? uploadedAt;

  DocumentInfo({
    this.fileUrl,
    this.fileName,
    this.expiryDate,
    this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'fileUrl': fileUrl,
      'fileName': fileName,
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'uploadedAt': uploadedAt != null ? Timestamp.fromDate(uploadedAt!) : null,
    };
  }

  factory DocumentInfo.fromMap(Map<String, dynamic>? map) {
    if (map == null) return DocumentInfo();
    return DocumentInfo(
      fileUrl: map['fileUrl'],
      fileName: map['fileName'],
      expiryDate: (map['expiryDate'] as Timestamp?)?.toDate(),
      uploadedAt: (map['uploadedAt'] as Timestamp?)?.toDate(),
    );
  }

  DocumentInfo copyWith({
    String? fileUrl,
    String? fileName,
    DateTime? expiryDate,
    DateTime? uploadedAt,
  }) {
    return DocumentInfo(
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      expiryDate: expiryDate ?? this.expiryDate,
      uploadedAt: uploadedAt ?? this.uploadedAt,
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

  bool get isExpiringVerySOon {
    if (expiryDate == null) return false;
    final daysUntilExpiry = expiryDate!.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 7 && daysUntilExpiry > 0;
  }

  int? get daysUntilExpiry {
    if (expiryDate == null) return null;
    return expiryDate!.difference(DateTime.now()).inDays;
  }
}

class VehicleDocuments {
  final DocumentInfo? registration;
  final DocumentInfo? insurance;
  final DocumentInfo? inspection;
  final DocumentInfo? operationCard;

  VehicleDocuments({
    this.registration,
    this.insurance,
    this.inspection,
    this.operationCard,
  });

  Map<String, dynamic> toMap() {
    return {
      'registration': registration?.toMap(),
      'insurance': insurance?.toMap(),
      'inspection': inspection?.toMap(),
      'operationCard': operationCard?.toMap(),
    };
  }

  factory VehicleDocuments.fromMap(Map<String, dynamic>? map) {
    if (map == null) return VehicleDocuments();
    return VehicleDocuments(
      registration: DocumentInfo.fromMap(map['registration'] as Map<String, dynamic>?),
      insurance: DocumentInfo.fromMap(map['insurance'] as Map<String, dynamic>?),
      inspection: DocumentInfo.fromMap(map['inspection'] as Map<String, dynamic>?),
      operationCard: DocumentInfo.fromMap(map['operationCard'] as Map<String, dynamic>?),
    );
  }

  VehicleDocuments copyWith({
    DocumentInfo? registration,
    DocumentInfo? insurance,
    DocumentInfo? inspection,
    DocumentInfo? operationCard,
  }) {
    return VehicleDocuments(
      registration: registration ?? this.registration,
      insurance: insurance ?? this.insurance,
      inspection: inspection ?? this.inspection,
      operationCard: operationCard ?? this.operationCard,
    );
  }

  List<MapEntry<String, DocumentInfo>> get allDocuments {
    final docs = <MapEntry<String, DocumentInfo>>[];
    if (registration != null) docs.add(MapEntry('registration', registration!));
    if (insurance != null) docs.add(MapEntry('insurance', insurance!));
    if (inspection != null) docs.add(MapEntry('inspection', inspection!));
    if (operationCard != null) docs.add(MapEntry('operationCard', operationCard!));
    return docs;
  }

  List<MapEntry<String, DocumentInfo>> get expiringDocuments {
    return allDocuments.where((doc) =>
      doc.value.isExpired || doc.value.isExpiringSoon
    ).toList();
  }
}

class Vehicle {
  final String? id;
  final String plateNumber;
  final String vehicleType;
  final String model;
  final int year;
  final String color;
  final String status;
  final String? driverId;
  final String? driverName;
  final VehicleDocuments documents;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Vehicle({
    this.id,
    required this.plateNumber,
    required this.vehicleType,
    required this.model,
    required this.year,
    required this.color,
    required this.status,
    this.driverId,
    this.driverName,
    VehicleDocuments? documents,
    required this.createdAt,
    this.updatedAt,
  }) : documents = documents ?? VehicleDocuments();

  Map<String, dynamic> toMap() {
    return {
      'plateNumber': plateNumber,
      'vehicleType': vehicleType,
      'model': model,
      'year': year,
      'color': color,
      'status': status,
      'driverId': driverId,
      'driverName': driverName,
      'documents': documents.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory Vehicle.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Vehicle(
      id: doc.id,
      plateNumber: data['plateNumber'] ?? '',
      vehicleType: data['vehicleType'] ?? '',
      model: data['model'] ?? '',
      year: data['year'] ?? DateTime.now().year,
      color: data['color'] ?? '',
      status: data['status'] ?? 'active',
      driverId: data['driverId'],
      driverName: data['driverName'],
      documents: VehicleDocuments.fromMap(data['documents'] as Map<String, dynamic>?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Vehicle copyWith({
    String? id,
    String? plateNumber,
    String? vehicleType,
    String? model,
    int? year,
    String? color,
    String? status,
    String? driverId,
    String? driverName,
    VehicleDocuments? documents,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      plateNumber: plateNumber ?? this.plateNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      model: model ?? this.model,
      year: year ?? this.year,
      color: color ?? this.color,
      status: status ?? this.status,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      documents: documents ?? this.documents,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get hasExpiringDocuments {
    return documents.expiringDocuments.isNotEmpty;
  }

  static String getDocumentTypeName(String type) {
    switch (type) {
      case 'registration':
        return 'الاستمارة';
      case 'insurance':
        return 'التأمين';
      case 'inspection':
        return 'الفحص الدوري';
      case 'operationCard':
        return 'كارت التشغيل';
      default:
        return type;
    }
  }
}
