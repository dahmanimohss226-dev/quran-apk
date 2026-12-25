import 'package:material_ui/material_ui.dart';
import '../models/quran_models.dart';
import '../services/settings_store.dart';
import '../theme/app_theme.dart';

/// إعداد الرواية والخلفية وحجم الخط ووضع القراءة.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.riwayat,
    required this.settings,
    required this.palette,
    required this.fontAvailability,
    required this.onChangeRiwaya,
    required this.onChangeFontSize,
    required this.onChangeBackground,
    required this.onChangeReadingMode,
  });

  final List<Riwaya> riwayat;
  final AppSettings settings;
  final AppPalette palette;
  final Map<String, bool> fontAvailability;
  final void Function(Riwaya riwaya) onChangeRiwaya;
  final void Function(double size) onChangeFontSize;
  final void Function(ReadingBackground bg) onChangeBackground;
  final void Function(ReadingMode mode) onChangeReadingMode;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final currentRiwaya = riwayat.firstWhere(
      (r) => r.id == settings.riwayaId,
      orElse: () => riwayat.first,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الإعدادات'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('الرواية', p),
            const SizedBox(height: 8),
            Text(
              'عند تبديل الرواية تُفتح نفس الصفحة تلقائياً (وما عدا حفص الإملائي: تُفتح نفس السورة).',
              style: TextStyle(fontSize: 18, height: 1.5, color: p.secondaryText),
            ),
            const SizedBox(height: 12),
            for (final r in riwayat) ...[
              _riwayaTile(r, r.id == settings.riwayaId, p),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 24),
            _sectionTitle('وضع القراءة', p),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _choiceButton(
                    label: 'نص متصل',
                    selected: settings.readingMode == ReadingMode.largeText ||
                        !currentRiwaya.hasPages,
                    palette: p,
                    onTap: () => onChangeReadingMode(ReadingMode.largeText),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _choiceButton(
                    label: 'المصحف\n(١٥ سطراً)',
                    selected: settings.readingMode == ReadingMode.mushaf &&
                        currentRiwaya.hasPages,
                    enabled: currentRiwaya.hasPages,
                    palette: p,
                    onTap: () => onChangeReadingMode(ReadingMode.mushaf),
                  ),
                ),
              ],
            ),
            if (!currentRiwaya.hasPages) ...[
              const SizedBox(height: 10),
              Text(
                'رواية «${currentRiwaya.name}» من ملف إملائي بلا تقسيم صفحات، لذا يتوفر وضع «نص متصل» فقط حالياً.',
                style: TextStyle(fontSize: 18, height: 1.5, color: p.secondaryText),
              ),
            ],
            const SizedBox(height: 24),
            _sectionTitle(
              'حجم خط القرآن: ${toArabicDigits(settings.fontSize.round())}',
              p,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 64),
                    ),
                    onPressed: () =>
                        onChangeFontSize(
                          (settings.fontSize - 4).clamp(26.0, 70.0).toDouble(),
                        ),
                    child: const Text('تصغير −', style: TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 64),
                    ),
                    onPressed: () =>
                        onChangeFontSize(
                          (settings.fontSize + 4).clamp(26.0, 70.0).toDouble(),
                        ),
                    child: const Text('تكبير +', style: TextStyle(fontSize: 22)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Slider(
              min: 26,
              max: 70,
              divisions: 22,
              value: settings.fontSize.clamp(26.0, 70.0).toDouble(),
              label: toArabicDigits(settings.fontSize.round()),
              onChanged: onChangeFontSize,
            ),
            const SizedBox(height: 24),
            _sectionTitle('لون الخلفية', p),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _bgButton(
                    label: 'كريمي',
                    selected: settings.background == ReadingBackground.cream,
                    swatch: AppPalette.cream.background,
                    textColor: AppPalette.cream.text,
                    palette: p,
                    onTap: () => onChangeBackground(ReadingBackground.cream),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _bgButton(
                    label: 'أبيض',
                    selected: settings.background == ReadingBackground.white,
                    swatch: AppPalette.white.background,
                    textColor: AppPalette.white.text,
                    palette: p,
                    onTap: () => onChangeBackground(ReadingBackground.white),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _bgButton(
                    label: 'داكن',
                    selected: settings.background == ReadingBackground.dark,
                    swatch: AppPalette.dark.background,
                    textColor: AppPalette.dark.text,
                    palette: p,
                    onTap: () => onChangeBackground(ReadingBackground.dark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, AppPalette p) => Text(
        text,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: p.primary,
        ),
      );

  Widget _riwayaTile(Riwaya r, bool selected, AppPalette p) {
    final hasFont = fontAvailability[r.id] ?? (r.font == null);
    final statusParts = <String>[
      if (r.hasPages) '${toArabicDigits(r.pages)} صفحة' else 'بلا صفحات (إملائي)',
      if (!hasFont) 'ملف الخط مفقود',
      if (!r.verified) 'قيد المراجعة البشرية',
    ];

    return Semantics(
      button: true,
      selected: selected,
      label: '${r.name}، ${statusParts.join('، ')}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChangeRiwaya(r),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? p.primary : p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 2.5 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 30,
                color: selected ? p.onPrimary : p.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: selected ? p.onPrimary : p.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusParts.join(' • '),
                      style: TextStyle(
                        fontSize: 17,
                        color: selected
                            ? p.onPrimary.withValues(alpha: 0.92)
                            : p.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choiceButton({
    required String label,
    required bool selected,
    required AppPalette palette,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label.replaceAll('\n', ' '),
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 80),
          backgroundColor: selected ? palette.primary : palette.surface,
          foregroundColor: selected ? palette.onPrimary : palette.text,
          side: BorderSide(
            color: enabled ? palette.primary : palette.border,
            width: 2,
          ),
        ),
        onPressed: enabled ? onTap : null,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _bgButton({
    required String label,
    required bool selected,
    required Color swatch,
    required Color textColor,
    required AppPalette palette,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'خلفية $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: swatch,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? palette.primary : palette.border,
              width: selected ? 4 : 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
