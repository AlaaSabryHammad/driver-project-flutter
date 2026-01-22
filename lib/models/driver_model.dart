import 'package:cloud_firestore/cloud_firestore.dart';

class Driver {
  final String? id;
  final String? userId; // ربط السائق بحساب المستخدم
  final String name;
  final String? email;
  final String phone;
  final String vehicleNumber;
  final String status;
  final String? photoUrl;
  final double basicSalary;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Driver({
    this.id,
    this.userId,
    required this.name,
    this.email,
    required this.phone,
    required this.vehicleNumber,
    required this.status,
    this.photoUrl,
    this.basicSalary = 0.0,
    required this.createdAt,
    this.updatedAt,
  });

  // Convert Driver to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'vehicleNumber': vehicleNumber,
      'status': status,
      'photoUrl': photoUrl,
      'basicSalary': basicSalary,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Create Driver from Firestore DocumentSnapshot
  factory Driver.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Driver(
      id: doc.id,
      userId: data['userId'],
      name: data['name'] ?? '',
      email: data['email'],
      phone: data['phone'] ?? '',
      vehicleNumber: data['vehicleNumber'] ?? '',
      status: data['status'] ?? 'inactive',
      photoUrl: data['photoUrl'],
      basicSalary: (data['basicSalary'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Create a copy of Driver with updated fields
  Driver copyWith({
    String? id,
    String? userId,
    String? name,
    String? email,
    String? phone,
    String? vehicleNumber,
    String? status,
    String? photoUrl,
    double? basicSalary,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Driver(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      status: status ?? this.status,
      photoUrl: photoUrl ?? this.photoUrl,
      basicSalary: basicSalary ?? this.basicSalary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
