/// نماذج بيانات قاعدة البيانات assets/quran.db
/// لا يُعدَّل أي نص قرآني عند القراءة أو العرض.
library;

class Riwaya {
  const Riwaya({
    required this.id,
    required this.name,
    required this.font,
    required this.sourceFile,
    required this.sha256,
    required this.verses,
    required this.pages,
    required this.verified,
  });

  final String id;
  final String name;
  final String? font;
  final String sourceFile;
  final String sha256;
  final int verses;
  final int pages;
  final bool verified;

  bool get hasPages => pages > 0;

  factory Riwaya.fromMap(Map<String, Object?> map) => Riwaya(
        id: map['id'] as String,
        name: map['name'] as String,
        font: map['font'] as String?,
        sourceFile: map['source_file'] as String,
        sha256: map['sha256'] as String,
        verses: map['verses'] as int,
        pages: map['pages'] as int,
        verified: (map['verified'] as int) == 1,
      );
}

class Surah {
  const Surah({
    required this.riwaya,
    required this.n,
    required this.name,
    required this.basmala,
    required this.page,
    required this.verses,
  });

  final String riwaya;
  final int n;
  final String name;
  final String? basmala;
  final int page;
  final int verses;

  bool get hasBasmala => basmala != null && basmala!.isNotEmpty;

  factory Surah.fromMap(Map<String, Object?> map) => Surah(
        riwaya: map['riwaya'] as String,
        n: map['n'] as int,
        name: map['name'] as String,
        basmala: map['basmala'] as String?,
        page: map['page'] as int,
        verses: map['verses'] as int,
      );
}

class Verse {
  const Verse({
    required this.id,
    required this.riwaya,
    required this.surah,
    required this.ayah,
    required this.page,
    required this.text,
  });

  final int id;
  final String riwaya;
  final int surah;
  final int ayah;
  final int page;
  final String text;

  factory Verse.fromMap(Map<String, Object?> map) => Verse(
        id: map['id'] as int,
        riwaya: map['riwaya'] as String,
        surah: map['surah'] as int,
        ayah: map['ayah'] as int,
        page: map['page'] as int,
        text: map['text'] as String,
      );
}

class PageLine {
  const PageLine({
    required this.riwaya,
    required this.page,
    required this.line,
    required this.text,
  });

  final String riwaya;
  final int page;
  final int line;
  final String text;

  factory PageLine.fromMap(Map<String, Object?> map) => PageLine(
        riwaya: map['riwaya'] as String,
        page: map['page'] as int,
        line: map['line'] as int,
        text: map['text'] as String,
      );
}

class SearchResultItem {
  const SearchResultItem({
    required this.verse,
    required this.surahName,
  });

  final Verse verse;
  final String surahName;
}

class ReadingPosition {
  const ReadingPosition({
    required this.surah,
    required this.ayah,
    required this.page,
    this.verseId,
  });

  final int surah;
  final int ayah;
  final int page;
  final int? verseId;

  String encode() => '$surah:$ayah:$page:${verseId ?? 0}';

  static ReadingPosition? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length < 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null || surah < 1 || surah > 114 || ayah < 1) {
      return null;
    }
    final page = parts.length >= 3 ? (int.tryParse(parts[2]) ?? 1) : 1;
    final parsedId = parts.length >= 4 ? int.tryParse(parts[3]) : null;
    return ReadingPosition(
      surah: surah,
      ayah: ayah,
      page: page < 1 ? 1 : page,
      verseId: (parsedId != null && parsedId > 0) ? parsedId : null,
    );
  }
}

enum ReadingBackground { cream, white, dark }

enum ReadingMode { largeText, mushaf }

/// تحويل الأرقام الإنجليزية إلى عربية-هندية لعرض أرقام الآيات والسور
String toArabicDigits(int value) => value
    .toString()
    .split('')
    .map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)])
    .join();
