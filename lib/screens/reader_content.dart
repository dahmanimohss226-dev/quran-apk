import '../models/quran_models.dart';

class ContinuousVerseRange {
  const ContinuousVerseRange({
    required this.verse,
    required this.textStart,
    required this.textEnd,
    required this.markerStart,
    required this.markerEnd,
  });

  final Verse verse;
  final int textStart;
  final int textEnd;
  final int markerStart;
  final int markerEnd;
}

class ContinuousPassage {
  const ContinuousPassage({required this.text, required this.verses});

  final String text;
  final List<ContinuousVerseRange> verses;

  ContinuousVerseRange? verseAtOffset(int offset) {
    if (verses.isEmpty) return null;
    for (var index = 0; index < verses.length; index++) {
      final range = verses[index];
      if (offset < range.textStart) return index == 0 ? range : verses[index - 1];
      if (offset < range.markerEnd) return range;
    }
    return verses.last;
  }
}

/// Joins source verses without altering any source character or diacritic.
ContinuousPassage assembleContinuousPassage(
  List<Verse> verses, {
  required bool orthographicHafs,
}) {
  final text = StringBuffer();
  final ranges = <ContinuousVerseRange>[];
  for (var index = 0; index < verses.length; index++) {
    final verse = verses[index];
    if (index > 0) text.write(' ');
    final textStart = text.length;
    text.write(verse.text);
    final textEnd = text.length;
    text.write(' ');
    final markerStart = text.length;
    text.write(orthographicHafs
        ? '﴿${toArabicDigits(verse.ayah)}﴾'
        : toArabicDigits(verse.ayah));
    ranges.add(ContinuousVerseRange(
      verse: verse,
      textStart: textStart,
      textEnd: textEnd,
      markerStart: markerStart,
      markerEnd: text.length,
    ));
  }
  return ContinuousPassage(text: text.toString(), verses: ranges);
}

int? nextSurahNumber(int current, {bool forward = true}) {
  final next = current + (forward ? 1 : -1);
  return next >= 1 && next <= 114 ? next : null;
}
