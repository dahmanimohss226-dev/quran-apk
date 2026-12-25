import 'package:material_ui/material_ui.dart';
import '../models/quran_models.dart';
import '../services/font_checker.dart';
import '../theme/app_theme.dart';

/// رسالة عربية واضحة تُعرض عند غياب ملف خط الرواية العثمانية،
/// منعاً لاستخدام خط رواية أخرى أو خط بديل.
class MissingFontNotice extends StatelessWidget {
  const MissingFontNotice({
    super.key,
    required this.riwaya,
    required this.palette,
    required this.onOpenSettings,
  });

  final Riwaya riwaya;
  final AppPalette palette;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final expectedPath = FontChecker.expectedAssetPath(riwaya.id) ?? 'assets/fonts/${riwaya.id}.ttf';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.primary, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.font_download_off, size: 56, color: palette.primary),
              const SizedBox(height: 16),
              Text(
                'خط الرواية غير متوفر',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'لضمان سلامة الرسم العثماني في رواية «${riwaya.name}»، لا يستعمل التطبيق خطاً بديلاً ولا خط رواية أخرى.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  height: 1.7,
                  color: palette.text,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'يرجى وضع ملف الخط الخاص بهذه الرواية من مجمع الملك فهد في المسار:\n$expectedPath',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  height: 1.6,
                  color: palette.secondaryText,
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                'https://qurancomplex.gov.sa/en/techquran/dev/',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  color: palette.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Semantics(
                button: true,
                label: 'افتح الإعدادات لاختيار رواية أخرى',
                child: FilledButton(
                  onPressed: onOpenSettings,
                  child: const Text('فتح الإعدادات'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
