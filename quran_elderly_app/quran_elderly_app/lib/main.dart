import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'models/quran_models.dart';
import 'screens/home_screen.dart';
import 'screens/index_screen.dart';
import 'screens/reading_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'services/font_checker.dart';
import 'services/progress_store.dart';
import 'services/quran_db.dart';
import 'services/settings_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuranElderlyApp());
}

class QuranElderlyApp extends StatefulWidget {
  const QuranElderlyApp({super.key});

  @override
  State<QuranElderlyApp> createState() => _QuranElderlyAppState();
}

class _QuranElderlyAppState extends State<QuranElderlyApp> {
  final QuranDatabase _db = QuranDatabase();
  final ProgressStore _progressStore = ProgressStore();
  final SettingsStore _settingsStore = SettingsStore();

  bool _ready = false;
  String? _loadError;

  List<Riwaya> _riwayat = const [];
  Map<String, bool> _fontAvailability = const {};
  AppSettings _settings = AppSettings.defaults;

  List<Surah> _surahs = const [];
  ReadingPosition _lastPosition =
      const ReadingPosition(surah: 1, ayah: 1, page: 1);
  ReadingPosition? _bookmark;

  Riwaya get _currentRiwaya => _riwayat.firstWhere(
        (r) => r.id == _settings.riwayaId,
        orElse: () => _riwayat.first,
      );

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _progressStore.dispose();
    _db.close();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final riwayat = await _db.getRiwayat();
      if (riwayat.isEmpty) {
        throw StateError('قاعدة البيانات لا تحتوي أي رواية.');
      }

      final fontMap = <String, bool>{};
      for (final r in riwayat) {
        fontMap[r.id] = await FontChecker.isAvailableFor(r);
      }

      var settings = await _settingsStore.load();
      if (!riwayat.any((r) => r.id == settings.riwayaId)) {
        final fallbackId =
            riwayat.any((r) => r.id == 'warsh') ? 'warsh' : riwayat.first.id;
        settings = settings.copyWith(riwayaId: fallbackId);
        await _settingsStore.save(settings);
      }

      final surahs = await _db.getSurahs(settings.riwayaId);
      final last = await _progressStore.last(settings.riwayaId) ??
          const ReadingPosition(surah: 1, ayah: 1, page: 1);
      final bookmark = await _progressStore.bookmark(settings.riwayaId);

      if (!mounted) return;
      setState(() {
        _riwayat = riwayat;
        _fontAvailability = fontMap;
        _settings = settings;
        _surahs = surahs;
        _lastPosition = last;
        _bookmark = bookmark;
        _ready = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
      });
    }
  }

  Future<void> _refreshPositionForCurrentRiwaya() async {
    final last = await _progressStore.last(_currentRiwaya.id) ??
        const ReadingPosition(surah: 1, ayah: 1, page: 1);
    final bookmark = await _progressStore.bookmark(_currentRiwaya.id);
    if (!mounted) return;
    setState(() {
      _lastPosition = last;
      _bookmark = bookmark;
    });
  }

  String _surahName(int n) {
    final match = _surahs.where((s) => s.n == n);
    if (match.isNotEmpty) return match.first.name;
    return 'سورة ${toArabicDigits(n)}';
  }

  Future<void> _handleChangeRiwaya(Riwaya nextRiwaya) async {
    final prevRiwaya = _currentRiwaya;
    if (nextRiwaya.id == prevRiwaya.id) return;

    await _progressStore.flush();
    final prevPos = await _progressStore.last(prevRiwaya.id) ?? _lastPosition;

    // قاعدة تبديل الرواية: افتح الصفحة نفسها لا رقم الآية نفسه.
    // ما عدا حفص الإملائي (لا صفحات): افتح السورة نفسها.
    ReadingPosition targetPos;
    if (prevRiwaya.hasPages && nextRiwaya.hasPages) {
      final page = prevPos.page.clamp(1, nextRiwaya.pages);
      final firstOnPage = await _db.getFirstVerseOnPage(nextRiwaya.id, page);
      targetPos = firstOnPage != null
          ? ReadingPosition(
              surah: firstOnPage.surah,
              ayah: firstOnPage.ayah,
              page: firstOnPage.page,
              verseId: firstOnPage.id,
            )
          : ReadingPosition(surah: prevPos.surah, ayah: 1, page: page);
    } else {
      final surahNum = prevPos.surah.clamp(1, 114);
      final surah = await _db.getSurah(nextRiwaya.id, surahNum);
      targetPos = ReadingPosition(
        surah: surahNum,
        ayah: 1,
        page: nextRiwaya.hasPages ? (surah?.page ?? 1) : 1,
      );
    }

    final newSettings = _settings.copyWith(
      riwayaId: nextRiwaya.id,
      readingMode: nextRiwaya.hasPages
          ? _settings.readingMode
          : ReadingMode.largeText,
    );
    await _settingsStore.save(newSettings);
    await _progressStore.saveLastNow(nextRiwaya.id, targetPos);

    final surahs = await _db.getSurahs(nextRiwaya.id);
    final bookmark = await _progressStore.bookmark(nextRiwaya.id);

    if (!mounted) return;
    setState(() {
      _settings = newSettings;
      _surahs = surahs;
      _lastPosition = targetPos;
      _bookmark = bookmark;
    });
  }

  Future<void> _updateSettings(AppSettings updated) async {
    await _settingsStore.save(updated);
    if (!mounted) return;
    setState(() {
      _settings = updated;
    });
  }

  Future<void> _openReading(
    BuildContext navContext, {
    required int surahNumber,
    int ayah = 1,
    int? page,
    int? verseId,
    bool replace = false,
  }) async {
    final riwaya = _currentRiwaya;
    final surah = await _db.getSurah(riwaya.id, surahNumber);
    if (surah == null) return;

    final verses = await _db.getVerses(riwaya.id, surahNumber);
    final targetPage = riwaya.hasPages
        ? (page ??
                (verseId != null
                    ? verses
                        .where((v) => v.id == verseId)
                        .map((v) => v.page)
                        .firstOrNull
                    : null) ??
                surah.page)
            .clamp(1, riwaya.pages)
        : 1;
    final pageLines =
        riwaya.hasPages ? await _db.getPageLines(riwaya.id, targetPage) : <PageLine>[];

    if (!mounted || !navContext.mounted) return;

    final route = MaterialPageRoute<void>(
      builder: (routeContext) => _ReadingHost(
        db: _db,
        riwaya: riwaya,
        initialSurah: surah,
        initialVerses: verses,
        initialPageLines: pageLines,
        initialPage: targetPage,
        initialAyah: ayah,
        initialVerseId: verseId,
        settings: _settings,
        fontAvailable: _fontAvailability[riwaya.id] ?? (riwaya.font == null),
        progressStore: _progressStore,
        initialBookmark: _bookmark,
        onFontSizeChanged: (size) =>
            _updateSettings(_settings.copyWith(fontSize: size)),
        onOpenIndex: () => _openIndex(routeContext),
        onOpenSettings: () => _openSettings(routeContext),
        onBookmarkSaved: (saved) {
          if (mounted) setState(() => _bookmark = saved);
        },
      ),
    );

    if (replace) {
      await Navigator.of(navContext).pushReplacement(route);
    } else {
      await Navigator.of(navContext).push(route);
    }
    await _refreshPositionForCurrentRiwaya();
  }

  Future<void> _openIndex(BuildContext navContext) async {
    final p = AppPalette.of(_settings.background);
    await Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (indexContext) => IndexScreen(
          riwaya: _currentRiwaya,
          surahs: _surahs,
          fontAvailable:
              _fontAvailability[_currentRiwaya.id] ?? (_currentRiwaya.font == null),
          palette: p,
          onSelectSurah: (surah) {
            _openReading(
              indexContext,
              surahNumber: surah.n,
              ayah: 1,
              page: _currentRiwaya.hasPages ? surah.page : 1,
              replace: true,
            );
          },
        ),
      ),
    );
  }

  Future<void> _openSearch(BuildContext navContext) async {
    final p = AppPalette.of(_settings.background);
    await Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (searchContext) => SearchScreen(
          db: _db,
          riwaya: _currentRiwaya,
          fontAvailable:
              _fontAvailability[_currentRiwaya.id] ?? (_currentRiwaya.font == null),
          palette: p,
          onSelectSurah: (surah) {
            _openReading(
              searchContext,
              surahNumber: surah.n,
              ayah: 1,
              page: _currentRiwaya.hasPages ? surah.page : 1,
              replace: true,
            );
          },
          onSelectVerse: (verse) {
            _openReading(
              searchContext,
              surahNumber: verse.surah,
              ayah: verse.ayah,
              page: _currentRiwaya.hasPages ? verse.page : 1,
              verseId: verse.id,
              replace: true,
            );
          },
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext navContext) async {
    await Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (context, localSetState) => SettingsScreen(
            riwayat: _riwayat,
            settings: _settings,
            palette: AppPalette.of(_settings.background),
            fontAvailability: _fontAvailability,
            onChangeRiwaya: (r) async {
              await _handleChangeRiwaya(r);
              if (context.mounted) localSetState(() {});
            },
            onChangeFontSize: (size) async {
              await _updateSettings(_settings.copyWith(fontSize: size));
              if (context.mounted) localSetState(() {});
            },
            onChangeBackground: (bg) async {
              await _updateSettings(_settings.copyWith(background: bg));
              if (context.mounted) localSetState(() {});
            },
            onChangeReadingMode: (mode) async {
              await _updateSettings(_settings.copyWith(readingMode: mode));
              if (context.mounted) localSetState(() {});
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(_settings.background);

    return MaterialApp(
      title: 'القرآن لكبار السن',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(_settings.background),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (homeContext) {
          if (_loadError != null) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'تعذّر فتح قاعدة البيانات:\n$_loadError',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
              ),
            );
          }

          if (!_ready) {
            return const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          return HomeScreen(
            riwaya: _currentRiwaya,
            lastSurahName: _surahName(_lastPosition.surah),
            lastPosition: _lastPosition,
            palette: palette,
            onContinueReading: () => _openReading(
              homeContext,
              surahNumber: _lastPosition.surah,
              ayah: _lastPosition.ayah,
              page: _lastPosition.page,
              verseId: _lastPosition.verseId,
            ),
            onOpenIndex: () => _openIndex(homeContext),
            onOpenSearch: () => _openSearch(homeContext),
            onOpenSettings: () => _openSettings(homeContext),
          );
        },
      ),
    );
  }
}

class _ReadingHost extends StatefulWidget {
  const _ReadingHost({
    required this.db,
    required this.riwaya,
    required this.initialSurah,
    required this.initialVerses,
    required this.initialPageLines,
    required this.initialPage,
    required this.initialAyah,
    this.initialVerseId,
    required this.settings,
    required this.fontAvailable,
    required this.progressStore,
    required this.initialBookmark,
    required this.onFontSizeChanged,
    required this.onOpenIndex,
    required this.onOpenSettings,
    required this.onBookmarkSaved,
  });

  final QuranDatabase db;
  final Riwaya riwaya;
  final Surah initialSurah;
  final List<Verse> initialVerses;
  final List<PageLine> initialPageLines;
  final int initialPage;
  final int initialAyah;
  final int? initialVerseId;
  final AppSettings settings;
  final bool fontAvailable;
  final ProgressStore progressStore;
  final ReadingPosition? initialBookmark;
  final void Function(double) onFontSizeChanged;
  final VoidCallback onOpenIndex;
  final VoidCallback onOpenSettings;
  final void Function(ReadingPosition) onBookmarkSaved;

  @override
  State<_ReadingHost> createState() => _ReadingHostState();
}

class _ReadingHostState extends State<_ReadingHost> {
  late Surah _surah = widget.initialSurah;
  late List<Verse> _verses = widget.initialVerses;
  late List<PageLine> _pageLines = widget.initialPageLines;
  late int _page = widget.initialPage;
  late int _startAyah = widget.initialAyah;
  late int? _startVerseId = widget.initialVerseId;
  late double _fontSize = widget.settings.fontSize;
  late ReadingPosition? _bookmark = widget.initialBookmark;

  Future<void> _loadSurah(
    int surahNumber, {
    int ayah = 1,
    int? verseId,
  }) async {
    final nextSurah = await widget.db.getSurah(widget.riwaya.id, surahNumber);
    if (nextSurah == null) return;
    final nextVerses = await widget.db.getVerses(widget.riwaya.id, surahNumber);
    final nextPage = widget.riwaya.hasPages ? nextSurah.page : 1;
    final nextLines = widget.riwaya.hasPages
        ? await widget.db.getPageLines(widget.riwaya.id, nextPage)
        : <PageLine>[];

    await widget.progressStore.saveLastNow(
      widget.riwaya.id,
      ReadingPosition(
        surah: nextSurah.n,
        ayah: ayah,
        page: nextPage,
        verseId: verseId,
      ),
    );

    if (!mounted) return;
    setState(() {
      _surah = nextSurah;
      _verses = nextVerses;
      _pageLines = nextLines;
      _page = nextPage;
      _startAyah = ayah;
      _startVerseId = verseId;
    });
  }

  Future<void> _loadPage(int pageNumber) async {
    if (!widget.riwaya.hasPages) return;
    final target = pageNumber.clamp(1, widget.riwaya.pages);
    final lines = await widget.db.getPageLines(widget.riwaya.id, target);
    final firstVerse = await widget.db.getFirstVerseOnPage(widget.riwaya.id, target);
    final nextSurah = firstVerse != null
        ? await widget.db.getSurah(widget.riwaya.id, firstVerse.surah)
        : _surah;

    if (firstVerse != null) {
      await widget.progressStore.saveLastNow(
        widget.riwaya.id,
        ReadingPosition(
          surah: firstVerse.surah,
          ayah: firstVerse.ayah,
          page: target,
          verseId: firstVerse.id,
        ),
      );
    }

    if (!mounted) return;
    setState(() {
      _page = target;
      _pageLines = lines;
      if (nextSurah != null) _surah = nextSurah;
      if (firstVerse != null) {
        _startAyah = firstVerse.ayah;
        _startVerseId = firstVerse.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ReadingScreen(
      riwaya: widget.riwaya,
      surah: _surah,
      verses: _verses,
      pageLines: _pageLines,
      currentPage: _page,
      startAyah: _startAyah,
      startVerseId: _startVerseId,
      fontSize: _fontSize,
      readingMode: widget.settings.readingMode,
      fontAvailable: widget.fontAvailable,
      palette: AppPalette.of(widget.settings.background),
      progressStore: widget.progressStore,
      bookmark: _bookmark,
      onFontSizeChanged: (newSize) {
        setState(() => _fontSize = newSize);
        widget.onFontSizeChanged(newSize);
      },
      onOpenIndex: widget.onOpenIndex,
      onOpenSettings: widget.onOpenSettings,
      onGoToBookmark: () {
        final bm = _bookmark;
        if (bm == null) return;
        if (widget.settings.readingMode == ReadingMode.mushaf &&
            widget.riwaya.hasPages) {
          _loadPage(bm.page);
        } else {
          _loadSurah(bm.surah, ayah: bm.ayah, verseId: bm.verseId);
        }
      },
      onBookmarkSaved: (saved) {
        setState(() => _bookmark = saved);
        widget.onBookmarkSaved(saved);
      },
      onPrevSurah: _surah.n > 1 ? () => _loadSurah(_surah.n - 1) : null,
      onNextSurah: _surah.n < 114 ? () => _loadSurah(_surah.n + 1) : null,
      onPrevPage: (widget.riwaya.hasPages && _page > 1)
          ? () => _loadPage(_page - 1)
          : null,
      onNextPage: (widget.riwaya.hasPages && _page < widget.riwaya.pages)
          ? () => _loadPage(_page + 1)
          : null,
    );
  }
}
