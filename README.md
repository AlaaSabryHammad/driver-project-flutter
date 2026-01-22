# نظام إدارة السائقين - Flutter 🚗

تطبيق Flutter متكامل لإدارة السائقين مع قاعدة بيانات Firebase Firestore.

## 🎯 المميزات

- ✅ واجهة عربية كاملة مع دعم RTL
- ✅ تصميم عصري (Dark Mode)
- ✅ إضافة سائقين جدد
- ✅ تعديل بيانات السائقين
- ✅ حذف السائقين
- ✅ بحث متقدم
- ✅ إحصائيات فورية
- ✅ تحديثات في الوقت الفعلي (Real-time)
- ✅ يعمل على جميع المنصات (Android, iOS, Web, Windows, macOS)

## 📋 المتطلبات

- Flutter SDK (3.9.2 أو أحدث)
- حساب Firebase
- Android Studio / VS Code
- Git

## 🚀 خطوات التشغيل

### 1. التحقق من تثبيت Flutter

```bash
flutter doctor
```

### 2. تثبيت المكتبات

```bash
cd driver_project_flutter
flutter pub get
```

### 3. التحقق من إعدادات Firebase

تم إعداد Firebase مسبقاً باستخدام المشروع `driver-pro-38943`.

الملف `lib/firebase_options.dart` يحتوي على جميع الإعدادات المطلوبة.

### 4. تشغيل التطبيق

#### للويب:
```bash
flutter run -d chrome
```

#### لـ Android:
```bash
flutter run -d android
```

#### لـ Windows:
```bash
flutter run -d windows
```

#### لعرض جميع الأجهزة المتاحة:
```bash
flutter devices
```

## 🗂️ هيكل المشروع

```
lib/
├── main.dart                      # نقطة البداية
├── firebase_options.dart          # إعدادات Firebase
├── models/
│   └── driver_model.dart         # نموذج بيانات السائق
├── services/
│   └── firebase_service.dart     # خدمات Firestore
└── screens/
    └── home_screen.dart          # الشاشة الرئيسية
```

## 📱 الشاشات

### الشاشة الرئيسية (Home Screen)
- إحصائيات السائقين
- نموذج إضافة سائق جديد
- قائمة السائقين مع البحث
- تعديل وحذف السائقين

## 🔥 Firestore Database

### مجموعة البيانات (Collection): `drivers`

```javascript
{
  name: String,              // اسم السائق
  phone: String,             // رقم الهاتف
  license: String,           // رقم الرخصة
  vehicleType: String,       // نوع المركبة (sedan, suv, van, truck)
  vehicleNumber: String,     // رقم المركبة
  status: String,            // الحالة (active, inactive)
  createdAt: Timestamp,      // تاريخ الإنشاء
  updatedAt: Timestamp       // تاريخ آخر تحديث
}
```

## 🎨 الألوان المستخدمة

- Primary: `#6366F1` (Indigo)
- Background: `#0F172A` (Dark Blue)
- Card: `#1E293B` (Slate)
- Success: Green
- Error: Red

## 📝 ملاحظات مهمة

1. **قواعد الأمان في Firestore**: تأكد من أن قواعد Firestore تسمح بالقراءة والكتابة:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /drivers/{document=**} {
      allow read, write: if true;
    }
  }
}
```

⚠️ **تحذير**: هذه القواعد للتطوير فقط. في الإنتاج، أضف مصادقة وقواعد أمان أقوى.

2. **اتجاه النص**: التطبيق يدعم RTL بشكل تلقائي للغة العربية.

3. **البحث**: البحث يعمل على جميع حقول السائق (الاسم، الهاتف، الرخصة، رقم المركبة).

## 🔧 التخصيص

### تغيير الألوان

عدّل في ملف `lib/main.dart`:

```dart
colorScheme: ColorScheme.fromSeed(
  seedColor: const Color(0xFF6366F1), // غيّر هذا اللون
  brightness: Brightness.dark,
),
```

### إضافة حقول جديدة

1. أضف الحقل في `lib/models/driver_model.dart`
2. حدّث methods `toMap()` و `fromFirestore()`
3. أضف الحقل في النموذج في `lib/screens/home_screen.dart`

## 🐛 حل المشكلات

### مشكلة: التطبيق لا يتصل بـ Firebase

**الحل**:
1. تحقق من أن Firestore Database مفعّل في Firebase Console
2. تحقق من قواعد الأمان
3. تحقق من اتصال الإنترنت
4. افتح Developer Console وابحث عن أخطاء

### مشكلة: خطأ في تثبيت المكتبات

**الحل**:
```bash
flutter clean
flutter pub get
```

### مشكلة: التطبيق لا يعمل على الويب

**الحل**:
```bash
flutter config --enable-web
flutter create .
flutter run -d chrome
```

## 📚 الموارد

- [Flutter Documentation](https://docs.flutter.dev/)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Firebase Console](https://console.firebase.google.com/)
- [Dart Language](https://dart.dev/)

## 🎯 التطوير المستقبلي

- [ ] إضافة مصادقة المستخدمين
- [ ] تصدير البيانات (Excel/PDF)
- [ ] إضافة صور للسائقين
- [ ] تتبع موقع السائق
- [ ] إشعارات push
- [ ] وضع offline mode
- [ ] تقارير مفصلة

## 📄 الترخيص

هذا المشروع مفتوح المصدر ومتاح للاستخدام الحر.

---

تم التطوير بواسطة Claude Code 🤖

**تاريخ الإنشاء**: يناير 2026
