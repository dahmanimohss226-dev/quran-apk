import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';

/// شاشة الفهرس: رقم السورة واسمها وعدد آياتها فقط (من جدول surah).
/// لا تُعرض الأجزاء أو الأحزاب أو مكي/مدني لأنها غير موجودة في قاعدة البيانات.
class IndexScreen extends StatelessWidget {
  const IndexScreen({
    super.key,
    required this.riwaya,
    required this.surahs,
    required this.fontAvailable,
    required this.palette,
    required this.onSelectSurah,
  });

  final Riwaya riwaya;
  final List<Surah> surahs;
  final bool fontAvailable;
  final AppPalette palette;
  final void Function(Surah surah) onSelectSurah;

  @override
  Widget build(BuildContext context) {
    final surahFont = (riwaya.font != null && fontAvailable) ? riwaya.font : null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('فهرس السور'),
        ),
        body: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          itemCount: surahs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final surah = surahs[index];
            return Semantics(
              button: true,
              label:
                  'سورة رقم ${surah.n}، ${surah.name}، عدد آياتها ${surah.verses}',
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelectSurah(surah),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 76),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          toArabicDigits(surah.n),
                          style: TextStyle(
                            color: palette.onPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          surah.name,
                          style: TextStyle(
                            fontFamily: surahFont,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: palette.text,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${toArabicDigits(surah.verses)} آية',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: palette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
