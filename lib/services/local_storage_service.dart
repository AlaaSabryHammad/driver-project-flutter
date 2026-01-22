import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _emailKey = 'saved_email';
  static const String _passwordKey = 'saved_password';
  static const String _rememberMeKey = 'remember_me';

  // حفظ بيانات تسجيل الدخول
  static Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, email);
    // تشفير بسيط لكلمة المرور (في الإنتاج يفضل استخدام flutter_secure_storage)
    final encodedPassword = base64Encode(utf8.encode(password));
    await prefs.setString(_passwordKey, encodedPassword);
    await prefs.setBool(_rememberMeKey, true);
  }

  // استرجاع بيانات تسجيل الدخول
  static Future<Map<String, String>?> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;

    if (!rememberMe) return null;

    final email = prefs.getString(_emailKey);
    final encodedPassword = prefs.getString(_passwordKey);

    if (email == null || encodedPassword == null) return null;

    try {
      final password = utf8.decode(base64Decode(encodedPassword));
      return {
        'email': email,
        'password': password,
      };
    } catch (e) {
      return null;
    }
  }

  // مسح بيانات تسجيل الدخول
  static Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    await prefs.remove(_passwordKey);
    await prefs.setBool(_rememberMeKey, false);
  }

  // التحقق من وجود بيانات محفوظة
  static Future<bool> hasCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
    if (!rememberMe) return false;

    final email = prefs.getString(_emailKey);
    final password = prefs.getString(_passwordKey);

    return email != null && password != null;
  }

  // الحصول على حالة "تذكرني"
  static Future<bool> getRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  // تعيين حالة "تذكرني"
  static Future<void> setRememberMe(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, value);

    // إذا تم إلغاء التفعيل، مسح البيانات المحفوظة
    if (!value) {
      await clearCredentials();
    }
  }
}
