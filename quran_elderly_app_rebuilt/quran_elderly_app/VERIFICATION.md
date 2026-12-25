# نتائج التحقق

## أوامر Flutter

محلياً، تعذّر تشغيل Flutter لأن الأمر غير موجود في `PATH`؛ الرسالة الفعلية كانت:
`The term 'flutter' is not recognized as a name of a cmdlet, function, script file, or executable program.`

| الأمر | النتيجة |
|---|---|
| `flutter analyze` | لم يبدأ محلياً: Flutter غير موجود |
| `flutter test` | لم تبدأ محلياً: Flutter غير موجود |
| `flutter build apk --release` | لم يبدأ محلياً: Flutter غير موجود |

أظهر آخر تشغيل GitHub Actions أن `flutter pub get` نجح، ثم فشل `flutter analyze`
لأن `RenderParagraph` لم يكن مستورداً بعد فصل Material عن Flutter SDK، وتبع ذلك
أخطاء nullable مرتبطة بفشل تعريف النوع. أُضيف استيراد `RenderParagraph` من
`package:flutter/rendering.dart` وعولجت تنبيهات `withOpacity` و`const` التي ظهرت
في السجل. هذه التعديلات لم تُشغّل بعد على Flutter؛ لم يصل التشغيل إلى `flutter test`
أو بناء APK. المستودع يحتوي نسخة التطبيق المحدّثة داخل مجلد فرعي، لذلك ضُبط workflow
ليعمل من مجلد التطبيق الذي يحتوي `pubspec.yaml` المحدّث.

## فحوصات الملفات

- قاعدة البيانات والخطوط الخمسة وملفات النماذج وخدمات قاعدة البيانات والخطوط والتقدم والبحث طابقت الأرشيف بايتاً ببايت.
- اقتصر تعديل `settings_store.dart` على تحويل قيمة حجم الخط المقيّدة إلى `double`.
- لا يحتوي AndroidManifest على إذن `INTERNET`.
- namespace وapplicationId يساويان `com.quran.elderly`.
- يوجد ملف `MainActivity.kt` واحد فقط، وملف `AndroidManifest.xml` بحالة الأحرف المطلوبة.
- ملفات موارد Android بصيغة XML صالحة.
- يحتفظ `assets/report.json` بمشكلتي المصدر المعروفتين الموضحتين في README.
