# خطوط مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC)

تم تضمين ملفات الخطوط الخمسة وتفعيلها في `pubspec.yaml`:

| الرواية | الملف المرفق | الملف الأصلي | اسم العائلة في `pubspec.yaml` |
|---|---|---|---|
| ورش عن نافع | `warsh.otf` | `UthmanicWarsh1 Ver05.otf` | `KFGQPC Warsh` |
| قالون عن نافع | `qalun.otf` | `UthmanicQaloon1 Ver05.otf` | `KFGQPC Qaloon` |
| شعبة عن عاصم | `shuba.otf` | `UthmanicShouba1 Ver05.otf` | `KFGQPC Shouba` |
| البزي عن ابن كثير | `bazzi.otf` | `UthmanicBazzi1 Ver06.otf` | `KFGQPC Bazzi` |
| السوسي عن أبي عمرو | `susi.otf` | `UthmanicSoosi1 Ver05.otf` | `KFGQPC Soosi` |

- رواية **حفص عن عاصم (رسم إملائي)** لا تحتاج خطاً خاصاً حالياً (قيمة `font` هي `null` في `quran.db`).
- **تحقق بصري مهم قبل النشر**: قارن الصفحات `1` و`2` و`50` و`573` و`604` لكل رواية عثمانية على مصحف مطبوع، وخصوصاً ظهور الأرقام اللاتينية (`0-9`) في أسطر مصحف البزي (`page_line`).
