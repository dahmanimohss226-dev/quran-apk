# نتائج التحقق

## أوامر Flutter

شُغّلت الأوامر التالية في بيئة العمل. انتهى كل أمر برمز خروج `1` لأن Flutter غير
مثبّت أو غير موجود في `PATH`؛ الرسالة الفعلية كانت: `The term 'flutter' is not
recognized as a name of a cmdlet, function, script file, or executable program.`

| الأمر | النتيجة |
|---|---|
| `flutter analyze` | لم يبدأ التحليل: أمر Flutter غير موجود |
| `flutter test` | لم تبدأ الاختبارات: أمر Flutter غير موجود |
| `flutter build apk --release` | لم يبدأ البناء: أمر Flutter غير موجود |

## فحوصات الملفات

- قاعدة البيانات والخطوط الخمسة وملفات النماذج وخدمات قاعدة البيانات والخطوط والتقدم والبحث طابقت الأرشيف بايتاً ببايت.
- اقتصر تعديل `settings_store.dart` على تحويل قيمة حجم الخط المقيّدة إلى `double`.
- لا يحتوي AndroidManifest على إذن `INTERNET`.
- namespace وapplicationId يساويان `com.quran.elderly`.
- يوجد ملف `MainActivity.kt` واحد فقط، وملف `AndroidManifest.xml` بحالة الأحرف المطلوبة.
- ملفات موارد Android بصيغة XML صالحة.
- يحتفظ `assets/report.json` بمشكلتي المصدر المعروفتين الموضحتين في README.
