import 'package:flutter_test/flutter_test.dart';
import 'package:quran_elderly_app/models/quran_models.dart';
import 'package:quran_elderly_app/screens/reader_content.dart';

Verse _verse(int id, int ayah, String text) => Verse(
      id: id,
      riwaya: 'hafs',
      surah: 1,
      ayah: ayah,
      page: 1,
      text: text,
    );

void main() {
  test('continuous assembly preserves every source ayah verbatim and in order', () {
    final source = [
      _verse(1, 1, 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'),
      _verse(2, 2, 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'),
      _verse(3, 3, 'الرَّحْمَٰنِ الرَّحِيمِ'),
      _verse(4, 4, 'مَالِكِ يَوْمِ الدِّينِ'),
    ];

    final passage = assembleContinuousPassage(source, orthographicHafs: true);

    expect(passage.verses, hasLength(source.length));
    expect(
      passage.text,
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴿١﴾ '
      'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ﴿٢﴾ '
      'الرَّحْمَٰنِ الرَّحِيمِ ﴿٣﴾ مَالِكِ يَوْمِ الدِّينِ ﴿٤﴾',
    );
    for (var index = 0; index < source.length; index++) {
      final range = passage.verses[index];
      expect(range.verse.id, source[index].id);
      expect(
        passage.text.substring(range.textStart, range.textEnd),
        source[index].text,
      );
    }
  });

  test('uthmani passage leaves the marker as digits only', () {
    final passage = assembleContinuousPassage(
      [_verse(1, 12, 'نَصٌّ')],
      orthographicHafs: false,
    );
    expect(passage.text, 'نَصٌّ ١٢');
  });

  test('continuous navigation advances from Al-Fatiha to Al-Baqarah', () {
    expect(nextSurahNumber(1), 2);
    expect(nextSurahNumber(114), isNull);
    expect(nextSurahNumber(1, forward: false), isNull);
  });
}
