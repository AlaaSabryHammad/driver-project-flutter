import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'local_storage_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _usersCollection = 'users';

  // الحصول على المستخدم الحالي
  User? get currentUser => _auth.currentUser;

  // تسجيل الدخول
  Future<UserModel?> signIn(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // تحديث آخر تسجيل دخول
      await _updateLastLogin(userCredential.user!.uid);

      // الحصول على بيانات المستخدم من Firestore
      UserModel? userModel = await getUserData(userCredential.user!.uid);

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // تسجيل الخروج
  Future<void> signOut() async {
    // مسح بيانات تسجيل الدخول المحفوظة
    await LocalStorageService.clearCredentials();
    await _auth.signOut();
  }

  // الحصول على بيانات المستخدم من Firestore
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(_usersCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في جلب بيانات المستخدم: $e');
    }
  }

  // تحديث آخر تسجيل دخول
  Future<void> _updateLastLogin(String uid) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({
        'lastLogin': Timestamp.now(),
      });
    } catch (e) {
      // تجاهل الخطأ إذا لم يكن المستخدم موجوداً
    }
  }

  // معالجة أخطاء Firebase Auth
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'لا يوجد مستخدم بهذا البريد الإلكتروني';
      case 'wrong-password':
        return 'كلمة المرور غير صحيحة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صالح';
      case 'user-disabled':
        return 'تم تعطيل هذا الحساب';
      case 'too-many-requests':
        return 'تم تجاوز عدد المحاولات، يرجى المحاولة لاحقاً';
      case 'network-request-failed':
        return 'فشل الاتصال بالإنترنت';
      default:
        return 'حدث خطأ في تسجيل الدخول: ${e.message}';
    }
  }

  // إنشاء مستخدم جديد (للأدمن فقط)
  Future<void> createUser({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    try {
      // استخدام تطبيق Firebase ثانوي لإنشاء المستخدم دون تسجيل خروج الأدمن الحالي
      FirebaseApp tempApp = await Firebase.initializeApp(
        name: 'tempApp',
        options: Firebase.app().options,
      );

      UserCredential userCredential = await FirebaseAuth.instanceFor(
        app: tempApp,
      ).createUserWithEmailAndPassword(email: email, password: password);

      // إضافة بيانات المستخدم إلى Firestore
      UserModel userModel = UserModel(
        uid: userCredential.user!.uid,
        email: email,
        name: name,
        role: role,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(_usersCollection)
          .doc(userCredential.user!.uid)
          .set(userModel.toMap());

      // حذف التطبيق الثانوي
      await tempApp.delete();
    } catch (e) {
      throw Exception('فشل في إنشاء المستخدم: $e');
    }
  }

  // إضافة سائق جديد مع إنشاء حساب مستخدم له
  Future<String> createDriverUser({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      // استخدام تطبيق Firebase ثانوي لإنشاء المستخدم
      FirebaseApp tempApp = await Firebase.initializeApp(
        name: 'tempDriverApp',
        options: Firebase.app().options,
      );

      UserCredential userCredential = await FirebaseAuth.instanceFor(
        app: tempApp,
      ).createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      // إضافة بيانات المستخدم إلى Firestore
      UserModel userModel = UserModel(
        uid: uid,
        email: email,
        name: name,
        role: UserRole.driver,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(_usersCollection)
          .doc(uid)
          .set(userModel.toMap());

      await tempApp.delete();

      return uid;
    } catch (e) {
      throw Exception('فشل في إنشاء حساب السائق: $e');
    }
  }

  // Stream للحصول على حالة المستخدم
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // إرسال رابط إعادة تعيين كلمة المرور
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // تغيير كلمة المرور
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        throw Exception('لا يوجد مستخدم مسجل دخول');
      }

      // إعادة المصادقة أولاً
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // تغيير كلمة المرور
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        throw Exception('كلمة المرور الحالية غير صحيحة');
      }
      throw _handleAuthException(e);
    }
  }

  // تحديث البريد الإلكتروني
  Future<void> updateEmail(String newEmail, String password) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        throw Exception('لا يوجد مستخدم مسجل دخول');
      }

      // إعادة المصادقة أولاً
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );

      await user.reauthenticateWithCredential(credential);

      // تحديث البريد الإلكتروني
      await user.updateEmail(newEmail);

      // تحديث البريد في Firestore
      await _firestore.collection(_usersCollection).doc(user.uid).update({
        'email': newEmail,
      });
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }
}
