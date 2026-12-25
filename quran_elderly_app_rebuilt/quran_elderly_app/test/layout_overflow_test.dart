import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_elderly_app/models/quran_models.dart';
import 'package:quran_elderly_app/screens/home_screen.dart';
import 'package:quran_elderly_app/screens/reading_screen.dart';
import 'package:quran_elderly_app/services/progress_store.dart';
import 'package:quran_elderly_app/theme/app_theme.dart';
import 'package:quran_elderly_app/widgets/original_text_scaler_scope.dart';

const _riwaya = Riwaya(
  id: 'hafs',
  name: 'حفص',
  font: null,
  sourceFile: 'test',
  sha256: '',
  verses: 2,
  pages: 0,
  verified: true,
);

const _surah = Surah(
  riwaya: 'hafs',
  n: 1,
  name: 'الفاتحة',
  basmala: null,
  page: 1,
  verses: 2,
);

const _verses = [
  Verse(id: 1, riwaya: 'hafs', surah: 1, ayah: 1, page: 1, text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'),
  Verse(id: 2, riwaya: 'hafs', surah: 1, ayah: 2, page: 1, text: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'),
];

const _pagedRiwaya = Riwaya(
  id: 'warsh',
  name: 'ورش',
  font: null,
  sourceFile: 'test',
  sha256: '',
  verses: 2,
  pages: 604,
  verified: true,
);

const _pagedSurah = Surah(
  riwaya: 'warsh',
  n: 1,
  name: 'الفاتحة',
  basmala: null,
  page: 1,
  verses: 2,
);

Widget _smallScreenApp(Widget home) => MaterialApp(
      builder: (context, child) {
        final media = MediaQuery.of(context).copyWith(
          size: const Size(360, 800),
          textScaler: const TextScaler.linear(2),
        );
        return OriginalTextScalerScope(
          textScaler: media.textScaler,
          child: MediaQuery(
            data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: 1.3)),
            child: child!,
          ),
        );
      },
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home and reader fit a 360 px screen with large system text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(_smallScreenApp(HomeScreen(
      riwaya: _riwaya,
      lastSurahName: _surah.name,
      lastPosition: const ReadingPosition(surah: 1, ayah: 1, page: 1),
      palette: AppPalette.cream,
      onContinueReading: () {},
      onOpenIndex: () {},
      onOpenSearch: () {},
      onOpenSettings: () {},
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final store = ProgressStore();
    await tester.pumpWidget(_smallScreenApp(ReadingScreen(
      riwaya: _riwaya,
      surahs: const [_surah],
      allVerses: _verses,
      initialSurah: _surah,
      pageLines: const [],
      currentPage: 1,
      startAyah: 1,
      startVerseId: 1,
      fontSize: 32,
      readingMode: ReadingMode.largeText,
      fontAvailable: true,
      palette: AppPalette.cream,
      progressStore: store,
      bookmark: null,
      onFontSizeChanged: (_) {},
      onOpenIndex: () {},
      onOpenSettings: () {},
      onGoToBookmark: () {},
      onBookmarkSaved: (_) {},
      onPageChanged: (_) {},
      onPositionChanged: (_) {},
      loadPageLines: (_) async => const [],
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final pageLines = List<PageLine>.generate(
      15,
      (index) => PageLine(
        riwaya: 'warsh',
        page: 1,
        line: index + 1,
        text: 'اِ۬لْحَمْدُ لِلهِ رَبِّ اِ۬لْعَٰلَمِينَ',
      ),
    );
    await tester.pumpWidget(_smallScreenApp(ReadingScreen(
      riwaya: _pagedRiwaya,
      surahs: const [_pagedSurah],
      allVerses: const [],
      initialSurah: _pagedSurah,
      pageLines: pageLines,
      currentPage: 1,
      startAyah: 1,
      fontSize: 32,
      readingMode: ReadingMode.mushaf,
      fontAvailable: true,
      palette: AppPalette.cream,
      progressStore: ProgressStore(),
      bookmark: null,
      onFontSizeChanged: (_) {},
      onOpenIndex: () {},
      onOpenSettings: () {},
      onGoToBookmark: () {},
      onBookmarkSaved: (_) {},
      onPageChanged: (_) {},
      onPositionChanged: (_) {},
      loadPageLines: (_) async => pageLines,
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
