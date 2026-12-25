import 'package:material_ui/material_ui.dart';

import '../models/quran_models.dart';
import '../theme/app_theme.dart';

class IndexScreen extends StatefulWidget {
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
  final ValueChanged<Surah> onSelectSurah;

  @override
  State<IndexScreen> createState() => _IndexScreenState();
}

class _IndexScreenState extends State<IndexScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _westernDigits(String input) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final output = StringBuffer();
    for (final rune in input.runes) {
      final character = String.fromCharCode(rune);
      final arabicIndex = arabic.indexOf(character);
      final persianIndex = persian.indexOf(character);
      if (arabicIndex >= 0) {
        output.write(arabicIndex);
      } else if (persianIndex >= 0) {
        output.write(persianIndex);
      } else {
        output.write(character);
      }
    }
    return output.toString();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final font = widget.fontAvailable ? widget.riwaya.font : null;
    final query = _query.trim().toLowerCase();
    final number = int.tryParse(_westernDigits(query));
    final visible = widget.surahs.where((surah) {
      if (query.isEmpty) return true;
      if (number != null) return surah.n == number;
      return surah.name.toLowerCase().contains(query);
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('فهرس السور')),
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          itemCount: visible.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 2),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  style: TextStyle(fontSize: 20, color: p.text),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم السورة أو رقمها',
                    prefixIcon: const Icon(Icons.search, size: 28),
                    filled: true,
                    fillColor: p.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: p.border),
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'مسح البحث',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              );
            }

            final surah = visible[index - 1];
            return Semantics(
              button: true,
              label: 'سورة رقم ${toArabicDigits(surah.n)}، ${surah.name}، ${toArabicDigits(surah.verses)} آية',
              child: InkWell(
                onTap: () => widget.onSelectSurah(surah),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
                          child: Center(
                            child: Text(
                              toArabicDigits(surah.n),
                              style: TextStyle(color: p.onPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          surah.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: font, fontSize: 24, fontWeight: FontWeight.w600, color: p.text),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${toArabicDigits(surah.verses)} آية',
                        style: TextStyle(fontSize: 16, color: p.secondaryText),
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
