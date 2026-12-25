import 'package:material_ui/material_ui.dart';
import '../models/quran_models.dart';
import '../services/quran_db.dart';
import '../theme/app_theme.dart';
import '../widgets/original_text_scaler_scope.dart';

/// شاشة البحث في الرواية المختارة فقط:
/// بكلمة أو جزء آية (searchKey + عمود key) أو اسم سورة أو رقم سورة أو رقم آية.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.db,
    required this.riwaya,
    required this.fontAvailable,
    required this.palette,
    required this.onSelectSurah,
    required this.onSelectVerse,
  });

  final QuranDatabase db;
  final Riwaya riwaya;
  final bool fontAvailable;
  final AppPalette palette;
  final void Function(Surah surah) onSelectSurah;
  final void Function(Verse verse) onSelectVerse;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  bool _searched = false;
  List<Surah> _surahs = const [];
  List<SearchResultItem> _verses = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() {
        _surahs = const [];
        _verses = const [];
        _searched = false;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final result = await widget.db.search(widget.riwaya.id, query);
    if (!mounted) return;
    setState(() {
      _surahs = result.surahs;
      _verses = result.verses;
      _searched = true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final media = MediaQuery.of(context);
    final quranTextScaler =
        OriginalTextScalerScope.maybeOf(context) ?? media.textScaler;
    final textFont =
        (widget.riwaya.font != null && widget.fontAvailable) ? widget.riwaya.font : null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('البحث'),
        ),
        body: Column(
          children: [
            Container(
              color: p.surface,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'البحث في رواية: ${widget.riwaya.name}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: p.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    style: TextStyle(fontSize: 24, color: p.text),
                    decoration: InputDecoration(
                      hintText: 'كلمة، جزء آية، اسم أو رقم سورة أو آية',
                      hintStyle: TextStyle(fontSize: 19, color: p.secondaryText),
                      filled: true,
                      fillColor: p.background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.primary, width: 2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.primary, width: 2),
                      ),
                      suffixIcon: _controller.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'مسح البحث',
                              iconSize: 28,
                              onPressed: () {
                                _controller.clear();
                                setState(() {
                                  _surahs = const [];
                                  _verses = const [];
                                  _searched = false;
                                });
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    button: true,
                    label: 'ابحث الآن',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 64),
                      ),
                      onPressed: _loading ? null : _runSearch,
                      icon: const Icon(Icons.search, size: 30),
                      label: const Text('ابحث', style: TextStyle(fontSize: 24)),
                    ),
                  ),
                ],
              ),
            ),
            if (_loading)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!_searched)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'اكتب كلمة أو جزء آية أو اسم سورة أو رقمها ثم اضغط «ابحث».',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.6,
                        color: p.secondaryText,
                      ),
                    ),
                  ),
                ),
              )
            else if (_surahs.isEmpty && _verses.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'لا توجد نتائج مطابقة في هذه الرواية.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, color: p.text),
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    if (_surahs.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text(
                          'السور المطابقة (${toArabicDigits(_surahs.length)})',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.primary,
                          ),
                        ),
                      ),
                      for (final surah in _surahs) ...[
                        Card(
                          color: p.surface,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: p.primary, width: 1.8),
                          ),
                          child: ListTile(
                            minVerticalPadding: 18,
                            onTap: () => widget.onSelectSurah(surah),
                            title: Text(
                              '${toArabicDigits(surah.n)} — ${surah.name}',
                              style: TextStyle(
                                fontFamily: textFont,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: p.text,
                              ),
                            ),
                            trailing: Text(
                              '${toArabicDigits(surah.verses)} آية',
                              style: TextStyle(
                                fontSize: 19,
                                color: p.secondaryText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ],
                    if (_verses.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text(
                          'الآيات المطابقة (${toArabicDigits(_verses.length)})',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.primary,
                          ),
                        ),
                      ),
                      for (final item in _verses) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => widget.onSelectVerse(item.verse),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.border, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  '${item.surahName} — آية ${toArabicDigits(item.verse.ayah)}',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: p.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                MediaQuery(
                                  data: media.copyWith(textScaler: quranTextScaler),
                                  child: Text(
                                    // نص الآية يُعرض حرفياً كما في قاعدة البيانات بدون أي تعديل
                                    item.verse.text,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontFamily: textFont,
                                      fontSize: 26,
                                      height: 2.0,
                                      color: p.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
