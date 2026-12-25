import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';

/// الشاشة الرئيسية: ثلاثة أزرار ضخمة فقط + زر صغير واضح للإعدادات.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.riwaya,
    required this.lastSurahName,
    required this.lastPosition,
    required this.palette,
    required this.onContinueReading,
    required this.onOpenIndex,
    required this.onOpenSearch,
    required this.onOpenSettings,
  });

  final Riwaya riwaya;
  final String lastSurahName;
  final ReadingPosition lastPosition;
  final AppPalette palette;
  final VoidCallback onContinueReading;
  final VoidCallback onOpenIndex;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenSettings;

  Widget _bigButton({
    required String label,
    String? subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool filled = true,
  }) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 38),
          const SizedBox(width: 14),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      label: subtitle == null ? label : '$label، $subtitle',
      child: filled
          ? FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(96),
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
              ),
              onPressed: onTap,
              child: child,
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(88),
                backgroundColor: palette.surface,
                foregroundColor: palette.text,
                side: BorderSide(color: palette.primary, width: 2.5),
              ),
              onPressed: onTap,
              child: child,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final continueSubtitle =
        '$lastSurahName — الآية ${toArabicDigits(lastPosition.ayah)}';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('القرآن لكبار السن'),
          actions: [
            Semantics(
              button: true,
              label: 'الإعدادات',
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: palette.onPrimary,
                  minimumSize: const Size(72, 56),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings, size: 24),
                label: const Text(
                  'الإعدادات',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      riwaya.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: palette.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _bigButton(
                      label: 'تابع القراءة',
                      subtitle: continueSubtitle,
                      icon: Icons.menu_book,
                      onTap: onContinueReading,
                      filled: true,
                    ),
                    const SizedBox(height: 18),
                    _bigButton(
                      label: 'الفهرس',
                      icon: Icons.format_list_numbered_rtl,
                      onTap: onOpenIndex,
                      filled: false,
                    ),
                    const SizedBox(height: 18),
                    _bigButton(
                      label: 'البحث',
                      icon: Icons.search,
                      onTap: onOpenSearch,
                      filled: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
