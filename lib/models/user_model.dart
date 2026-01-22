import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin, // يستطيع كل شيء
  manager, // يستطيع إضافة وتعديل وحذف السائقين وعرض التقارير
  monitor, // يستطيع عرض التقارير وإضافة تقرير جديد فقط
  driver, // سائق - له صلاحيات محدودة
}

class UserModel {
  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final DateTime createdAt;
  final DateTime? lastLogin;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.createdAt,
    this.lastLogin,
  });

  // التحويل إلى Map لـ Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'role': role.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLogin': lastLogin != null ? Timestamp.fromDate(lastLogin!) : null,
    };
  }

  // الإنشاء من Firestore DocumentSnapshot
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: data['uid'] ?? doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == data['role'],
        orElse: () => UserRole.monitor,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLogin: (data['lastLogin'] as Timestamp?)?.toDate(),
    );
  }

  // التحقق من الصلاحيات
  bool get canManageDrivers =>
      role == UserRole.admin || role == UserRole.manager;
  bool get canViewReports => true; // الجميع يستطيع عرض التقارير
  bool get canAddReports => true; // الجميع يستطيع إضافة تقارير
  bool get isAdmin => role == UserRole.admin;

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    UserRole? role,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
