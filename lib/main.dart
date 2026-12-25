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
import 'widgets/original_text_scaler_scope.dart';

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
  final ValueNotifier<_ReaderRuntime?> _runtime = ValueNotifier(null);

  bool _ready = false;
  String? _loadError;
  List<Riwaya> _riwayat = const [];
  Map<String, bool> _fontAvailability = const {};
  AppSettings _settings = AppSettings.defaults;
  List<Surah> _surahs = const [];
  List<Verse> _allVerses = const [];
  ReadingPosition _lastPosition =
      const ReadingPosition(surah: 1, ayah: 1, page: 1);
  ReadingPosition? _bookmark;

  Riwaya get _currentRiwaya => _riwayat.firstWhere(
        (riwaya) => riwaya.id == _settings.riwayaId,
        orElse: () => _riwayat.first,
      );

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _runtime.dispose();
    _progressStore.dispose();
    _db.close();
    super.dispose();
  }

  void _publishRuntime() {
    if (!_ready || _riwayat.isEmpty) return;
    final riwaya = _currentRiwaya;
    _runtime.value = _ReaderRuntime(
      riwaya: riwaya,
      surahs: _surahs,
      allVerses: _allVerses,
      settings: _settings,
      fontAvailable: _fontAvailability[riwaya.id] ?? (riwaya.font == null),
      bookmark: _bookmark,
      lastPosition: _lastPosition,
    );
  }

  Future<void> _bootstrap() async {
    try {
      final riwayat = await _db.getRiwayat();
      if (riwayat.isEmpty) throw StateError('قاعدة البيانات لا تحتوي أي رواية.');

      final fontMap = <String, bool>{};
      for (final riwaya in riwayat) {
        fontMap[riwaya.id] = await FontChecker.isAvailableFor(riwaya);
      }

      var settings = await _settingsStore.load();
      if (!riwayat.any((riwaya) => riwaya.id == settings.riwayaId)) {
        final fallback = riwayat.any((riwaya) => riwaya.id == 'warsh')
            ? 'warsh'
            : riwayat.first.id;
        settings = settings.copyWith(riwayaId: fallback);
        await _settingsStore.save(settings);
      }

      final surahs = await _db.getSurahs(settings.riwayaId);
      final allVerses = await _db.getAllVerses(settings.riwayaId);
      final last = await _progressStore.last(settings.riwayaId) ??
          const ReadingPosition(surah: 1, ayah: 1, page: 1);
      final bookmark = await _progressStore.bookmark(settings.riwayaId);

      if (!mounted) return;
      setState(() {
        _riwayat = riwayat;
        _fontAvailability = fontMap;
        _settings = settings;
        _surahs = surahs;
        _allVerses = allVerses;
        _lastPosition = last;
        _bookmark = bookmark;
        _ready = true;
      });
      _publishRuntime();
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error.toString());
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
    _publishRuntime();
  }

  String _surahName(int number) {
    final match = _surahs.where((surah) => surah.n == number).firstOrNull;
    return match?.name ?? 'سورة ${toArabicDigits(number)}';
  }

  Future<void> _handleChangeRiwaya(Riwaya nextRiwaya) async {
    final previousRiwaya = _currentRiwaya;
    if (nextRiwaya.id == previousRiwaya.id) return;

    await _progressStore.flush();
    final previousPosition =
        await _progressStore.last(previousRiwaya.id) ?? _lastPosition;

    ReadingPosition target;
    if (previousRiwaya.hasPages && nextRiwaya.hasPages) {
      final page = previousPosition.page.clamp(1, nextRiwaya.pages).toInt();
      final firstVerse = await _db.getFirstVerseOnPage(nextRiwaya.id, page);
      target = firstVerse == null
          ? ReadingPosition(surah: previousPosition.surah, ayah: 1, page: page)
          : ReadingPosition(
              surah: firstVerse.surah,
              ayah: firstVerse.ayah,
              page: firstVerse.page,
              verseId: firstVerse.id,
            );
    } else {
      final surahNumber = previousPosition.surah.clamp(1, 114).toInt();
      final surah = await _db.getSurah(nextRiwaya.id, surahNumber);
      target = ReadingPosition(
        surah: surahNumber,
        ayah: 1,
        page: nextRiwaya.hasPages ? (surah?.page ?? 1) : 1,
      );
    }

    final updatedSettings = _settings.copyWith(
      riwayaId: nextRiwaya.id,
      readingMode: nextRiwaya.hasPages
          ? _settings.readingMode
          : ReadingMode.largeText,
    );
    await _settingsStore.save(updatedSettings);
    await _progressStore.saveLastNow(nextRiwaya.id, target);
    final surahs = await _db.getSurahs(nextRiwaya.id);
    final allVerses = await _db.getAllVerses(nextRiwaya.id);
    final bookmark = await _progressStore.bookmark(nextRiwaya.id);

    if (!mounted) return;
    setState(() {
      _settings = updatedSettings;
      _surahs = surahs;
      _allVerses = allVerses;
      _lastPosition = target;
      _bookmark = bookmark;
    });
    _publishRuntime();
  }

  Future<void> _updateSettings(AppSettings updated) async {
    await _settingsStore.save(updated);
    if (!mounted) return;
    setState(() => _settings = updated);
    _publishRuntime();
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

    final verse = verseId == null
        ? _allVerses
            .where((item) => item.surah == surahNumber && item.ayah == ayah)
            .firstOrNull
        : _allVerses.where((item) => item.id == verseId).firstOrNull;
    final targetPage = riwaya.hasPages
        ? (page ?? verse?.page ?? surah.page).clamp(1, riwaya.pages).toInt()
        : 1;
    final pageLines = riwaya.hasPages
        ? await _db.getPageLines(riwaya.id, targetPage)
        : <PageLine>[];
    if (!mounted || !navContext.mounted) return;

    final route = MaterialPageRoute<void>(
      builder: (routeContext) => _ReadingHost(
        db: _db,
        runtime: _runtime,
        progressStore: _progressStore,
        initialSurah: surah,
        initialPageLines: pageLines,
        initialPage: targetPage,
        initialAyah: ayah,
        initialVerseId: verseId ?? verse?.id,
        onFontSizeChanged: (size) =>
            _updateSettings(_settings.copyWith(fontSize: size)),
        onOpenIndex: () => _openIndex(routeContext),
        onOpenSettings: () => _openSettings(routeContext),
        onBookmarkSaved: (saved) {
          if (!mounted) return;
          setState(() => _bookmark = saved);
          _publishRuntime();
        },
      ),
    );

    final navigator = Navigator.of(navContext, rootNavigator: true);
    if (replace) {
      await navigator.pushAndRemoveUntil<void>(route, (existing) => existing.isFirst);
    } else {
      await navigator.push<void>(route);
    }
    await _progressStore.flush();
    await _refreshPositionForCurrentRiwaya();
  }

  Future<void> _openIndex(BuildContext navContext) async {
    final palette = AppPalette.of(_settings.background);
    await Navigator.of(navContext, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (indexContext) => IndexScreen(
          riwaya: _currentRiwaya,
          surahs: _surahs,
          fontAvailable:
              _fontAvailability[_currentRiwaya.id] ?? (_currentRiwaya.font == null),
          palette: palette,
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
    final palette = AppPalette.of(_settings.background);
    await Navigator.of(navContext, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (searchContext) => SearchScreen(
          db: _db,
          riwaya: _currentRiwaya,
          fontAvailable:
              _fontAvailability[_currentRiwaya.id] ?? (_currentRiwaya.font == null),
          palette: palette,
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
    await Navigator.of(navContext, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (context, localSetState) => SettingsScreen(
            riwayat: _riwayat,
            settings: _settings,
            palette: AppPalette.of(_settings.background),
            fontAvailability: _fontAvailability,
            onChangeRiwaya: (riwaya) async {
              await _handleChangeRiwaya(riwaya);
              if (context.mounted) localSetState(() {});
            },
            onChangeFontSize: (size) async {
              await _updateSettings(_settings.copyWith(fontSize: size));
              if (context.mounted) localSetState(() {});
            },
            onChangeBackground: (background) async {
              await _updateSettings(_settings.copyWith(background: background));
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
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return OriginalTextScalerScope(
          textScaler: media.textScaler,
          child: MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(maxScaleFactor: 1.3),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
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
              child: Scaffold(body: Center(child: CircularProgressIndicator())),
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

class _ReaderRuntime {
  const _ReaderRuntime({
    required this.riwaya,
    required this.surahs,
    required this.allVerses,
    required this.settings,
    required this.fontAvailable,
    required this.bookmark,
    required this.lastPosition,
  });

  final Riwaya riwaya;
  final List<Surah> surahs;
  final List<Verse> allVerses;
  final AppSettings settings;
  final bool fontAvailable;
  final ReadingPosition? bookmark;
  final ReadingPosition lastPosition;
}

class _ReadingHost extends StatefulWidget {
  const _ReadingHost({
    required this.db,
    required this.runtime,
    required this.progressStore,
    required this.initialSurah,
    required this.initialPageLines,
    required this.initialPage,
    required this.initialAyah,
    required this.initialVerseId,
    required this.onFontSizeChanged,
    required this.onOpenIndex,
    required this.onOpenSettings,
    required this.onBookmarkSaved,
  });

  final QuranDatabase db;
  final ValueListenable<_ReaderRuntime?> runtime;
  final ProgressStore progressStore;
  final Surah initialSurah;
  final List<PageLine> initialPageLines;
  final int initialPage;
  final int initialAyah;
  final int? initialVerseId;
  final ValueChanged<double> onFontSizeChanged;
  final VoidCallback onOpenIndex;
  final VoidCallback onOpenSettings;
  final ValueChanged<ReadingPosition> onBookmarkSaved;

  @override
  State<_ReadingHost> createState() => _ReadingHostState();
}

class _ReadingHostState extends State<_ReadingHost> {
  late _ReaderRuntime _runtime;
  late Surah _surah;
  late List<PageLine> _pageLines;
  late int _page;
  late int _startAyah;
  late int? _startVerseId;
  int _pageRequest = 0;

  @override
  void initState() {
    super.initState();
    _runtime = widget.runtime.value!;
    _surah = widget.initialSurah;
    _pageLines = widget.initialPageLines;
    _page = widget.initialPage;
    _startAyah = widget.initialAyah;
    _startVerseId = widget.initialVerseId;
    widget.runtime.addListener(_onRuntimeChanged);
  }

  @override
  void didUpdateWidget(covariant _ReadingHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.runtime != widget.runtime) {
      oldWidget.runtime.removeListener(_onRuntimeChanged);
      widget.runtime.addListener(_onRuntimeChanged);
      _onRuntimeChanged();
    }
  }

  Future<void> _onRuntimeChanged() async {
    final next = widget.runtime.value;
    if (next == null || !mounted) return;
    final riwayaChanged = next.riwaya.id != _runtime.riwaya.id;
    if (!riwayaChanged) {
      setState(() => _runtime = next);
      return;
    }

    _pageRequest++;
    final position = next.lastPosition;
    final surah = next.surahs.where((item) => item.n == position.surah).firstOrNull;
    if (surah == null) return;
    final lines = next.riwaya.hasPages
        ? await widget.db.getPageLines(next.riwaya.id, position.page)
        : <PageLine>[];
    if (!mounted || !identical(widget.runtime.value, next)) return;
    setState(() {
      _runtime = next;
      _surah = surah;
      _page = position.page;
      _startAyah = position.ayah;
      _startVerseId = position.verseId;
      _pageLines = lines;
    });
  }

  Future<void> _loadSurahTarget(
    int surahNumber, {
    int ayah = 1,
    int? verseId,
  }) async {
    final riwaya = _runtime.riwaya;
    final surah = _runtime.surahs.where((item) => item.n == surahNumber).firstOrNull;
    if (surah == null) return;
    final verse = verseId == null
        ? _runtime.allVerses
            .where((item) => item.surah == surahNumber && item.ayah == ayah)
            .firstOrNull
        : _runtime.allVerses.where((item) => item.id == verseId).firstOrNull;
    final page = riwaya.hasPages ? (verse?.page ?? surah.page) : 1;
    await widget.progressStore.saveLastNow(
      riwaya.id,
      ReadingPosition(
        surah: surahNumber,
        ayah: ayah,
        page: page,
        verseId: verse?.id ?? verseId,
      ),
    );
    if (!mounted) return;
    setState(() {
      _surah = surah;
      _page = page;
      _startAyah = ayah;
      _startVerseId = verse?.id ?? verseId;
    });
  }

  Future<void> _loadPage(
    int pageNumber, {
    int? targetSurah,
    int? targetAyah,
    int? targetVerseId,
  }) async {
    final riwaya = _runtime.riwaya;
    if (!riwaya.hasPages) return;
    final request = ++_pageRequest;
    final page = pageNumber.clamp(1, riwaya.pages).toInt();
    final lines = await widget.db.getPageLines(riwaya.id, page);
    final firstVerse = await widget.db.getFirstVerseOnPage(riwaya.id, page);
    if (!mounted || request != _pageRequest || riwaya.id != _runtime.riwaya.id) return;
    final selectedVerse = targetVerseId == null
        ? null
        : _runtime.allVerses.where((item) => item.id == targetVerseId).firstOrNull;
    final target = selectedVerse ??
        (targetSurah != null && targetAyah != null
            ? _runtime.allVerses
                .where((item) => item.surah == targetSurah && item.ayah == targetAyah)
                .firstOrNull
            : null) ??
        firstVerse;
    final surahNumber = target?.surah ?? targetSurah ?? _surah.n;
    final surah = _runtime.surahs.where((item) => item.n == surahNumber).firstOrNull ?? _surah;
    final ayah = target?.ayah ?? targetAyah ?? 1;
    final id = target?.id ?? targetVerseId;
    await widget.progressStore.saveLastNow(
      riwaya.id,
      ReadingPosition(surah: surah.n, ayah: ayah, page: page, verseId: id),
    );
    if (!mounted) return;
    setState(() {
      _page = page;
      _pageLines = lines;
      _surah = surah;
      _startAyah = ayah;
      _startVerseId = id;
    });
  }

  @override
  void dispose() {
    widget.runtime.removeListener(_onRuntimeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final runtime = _runtime;
    return ReadingScreen(
      key: ValueKey(runtime.riwaya.id),
      riwaya: runtime.riwaya,
      surahs: runtime.surahs,
      allVerses: runtime.allVerses,
      initialSurah: _surah,
      pageLines: _pageLines,
      currentPage: _page,
      startAyah: _startAyah,
      startVerseId: _startVerseId,
      fontSize: runtime.settings.fontSize,
      readingMode: runtime.settings.readingMode,
      fontAvailable: runtime.fontAvailable,
      palette: AppPalette.of(runtime.settings.background),
      progressStore: widget.progressStore,
      bookmark: runtime.bookmark,
      onFontSizeChanged: widget.onFontSizeChanged,
      onOpenIndex: widget.onOpenIndex,
      onOpenSettings: widget.onOpenSettings,
      onGoToBookmark: () {
        final bookmark = runtime.bookmark;
        if (bookmark == null) return;
        if (runtime.settings.readingMode == ReadingMode.mushaf && runtime.riwaya.hasPages) {
          _loadPage(
            bookmark.page,
            targetSurah: bookmark.surah,
            targetAyah: bookmark.ayah,
            targetVerseId: bookmark.verseId,
          );
        } else {
          _loadSurahTarget(bookmark.surah, ayah: bookmark.ayah, verseId: bookmark.verseId);
        }
      },
      onBookmarkSaved: widget.onBookmarkSaved,
      onPageChanged: (page) => _loadPage(page),
      onPositionChanged: (position) {
        _surah = runtime.surahs
                .where((item) => item.n == position.surah)
                .firstOrNull ??
            _surah;
        _page = position.page;
        _startAyah = position.ayah;
        _startVerseId = position.verseId;
      },
      loadPageLines: (page) => widget.db.getPageLines(runtime.riwaya.id, page),
    );
  }
}
