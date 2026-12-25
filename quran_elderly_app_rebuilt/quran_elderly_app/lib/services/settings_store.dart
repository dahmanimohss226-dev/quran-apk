import 'package:shared_preferences/shared_preferences.dart';
import '../models/quran_models.dart';

class AppSettings {
  const AppSettings({
    required this.riwayaId,
    required this.fontSize,
    required this.background,
    required this.readingMode,
  });

  final String riwayaId;
  final double fontSize;
  final ReadingBackground background;
  final ReadingMode readingMode;

  static const AppSettings defaults = AppSettings(
    riwayaId: 'warsh',
    fontSize: 34,
    background: ReadingBackground.cream,
    readingMode: ReadingMode.largeText,
  );

  AppSettings copyWith({
    String? riwayaId,
    double? fontSize,
    ReadingBackground? background,
    ReadingMode? readingMode,
  }) =>
      AppSettings(
        riwayaId: riwayaId ?? this.riwayaId,
        fontSize: (fontSize ?? this.fontSize).clamp(26.0, 70.0).toDouble(),
        background: background ?? this.background,
        readingMode: readingMode ?? this.readingMode,
      );
}

class SettingsStore {
  static const _kRiwaya = 'settings_riwaya';
  static const _kFontSize = 'settings_font_size';
  static const _kBackground = 'settings_background';
  static const _kReadingMode = 'settings_reading_mode';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final riwayaId = prefs.getString(_kRiwaya) ?? AppSettings.defaults.riwayaId;
    final fontSize = (prefs.getDouble(_kFontSize) ?? AppSettings.defaults.fontSize)
        .clamp(26.0, 70.0)
        .toDouble();
    final bgName = prefs.getString(_kBackground);
    final modeName = prefs.getString(_kReadingMode);

    final background = ReadingBackground.values.firstWhere(
      (b) => b.name == bgName,
      orElse: () => AppSettings.defaults.background,
    );
    final readingMode = ReadingMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => AppSettings.defaults.readingMode,
    );

    return AppSettings(
      riwayaId: riwayaId,
      fontSize: fontSize,
      background: background,
      readingMode: readingMode,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRiwaya, settings.riwayaId);
    await prefs.setDouble(
      _kFontSize,
      settings.fontSize.clamp(26.0, 70.0).toDouble(),
    );
    await prefs.setString(_kBackground, settings.background.name);
    await prefs.setString(_kReadingMode, settings.readingMode.name);
  }
}
