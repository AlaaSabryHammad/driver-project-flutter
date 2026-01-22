# إنشاء حساب الأدمن

لإنشاء حساب الأدمن، يرجى اتباع الخطوات التالية:

## الخطوة 1: تفعيل Firebase Authentication

1. اذهب إلى Firebase Console: https://console.firebase.google.com/project/driver-pro-38943
2. اضغط على "Authentication" من القائمة الجانبية
3. اضغط على "Get Started" أو "البدء"
4. فعّل "Email/Password" كطريقة تسجيل دخول

## الخطوة 2: إنشاء حساب الأدمن

### طريقة 1: من Firebase Console (الأسهل)

1. في صفحة Authentication، اضغط على "Add User" أو "إضافة مستخدم"
2. أدخل البيانات التالية:
   - Email: `alaa.handaza@gmail.com`
   - Password: `123456789`
3. اضغط "Add User"
4. انسخ UID المستخدم الذي تم إنشاؤه

### طريقة 2: من خلال التطبيق

سنقوم بإنشاء صفحة مؤقتة لإنشاء الحساب الأول.

## الخطوة 3: إضافة بيانات المستخدم في Firestore

1. اذهب إلى Firestore Database في Firebase Console
2. أنشئ مجموعة جديدة باسم `users`
3. أنشئ مستند جديد بـ UID المستخدم الذي نسخته
4. أضف الحقول التالية:

```json
{
  "uid": "UID_المستخدم_هنا",
  "email": "alaa.handaza@gmail.com",
  "name": "علاء",
  "role": "admin",
  "createdAt": <Timestamp الحالي>,
  "lastLogin": null
}
```

## البديل: استخدام الكود المؤقت

إذا كنت تريد إنشاء المستخدم من خلال الكود، يمكنك استخدام الكود التالي مؤقتاً:

```dart
// في أي مكان في التطبيق (مثلاً زر مخفي في صفحة Login)
await _authService.createUser(
  email: 'alaa.handaza@gmail.com',
  password: '123456789',
  name: 'علاء',
  role: UserRole.admin,
);
```

## ملاحظات مهمة

- بعد إنشاء الحساب الأول، يمكنك تسجيل الدخول باستخدام:
  - Email: alaa.handaza@gmail.com
  - Password: 123456789

- يمكن للأدمن إنشاء حسابات جديدة للمدراء والمراقبين من داخل التطبيق لاحقاً

- تأكد من إنشاء الـ indexes المطلوبة في Firestore (كما تم توضيحه سابقاً)
