import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/quran_models.dart';
import 'search_key.dart';

/// طبقة الوصول لقاعدة البيانات assets/quran.db (للقراءة فقط).
/// لا يتم تعديل أو تطبيع أي نص قرآني عند العرض.
class QuranDatabase {
  Database? _db;

  Future<Database> _open() async {
    if (_db != null && _db!.isOpen) return _db!;

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'quran.db');
    final file = File(dbPath);

    final assetData = await rootBundle.load('assets/quran.db');
    final bytes = assetData.buffer
        .asUint8List(assetData.offsetInBytes, assetData.lengthInBytes);

    // إعادة النسخ فقط إذا كان الملف غير موجود أو تغيّر حجمه.
    if (!await file.exists() || await file.length() != bytes.length) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    }

    _db = await openDatabase(dbPath, readOnly: true);
    return _db!;
  }

  /// قائمة الروايات الموجودة فعلاً في قاعدة البيانات فقط (ورش أولاً).
  Future<List<Riwaya>> getRiwayat() async {
    final db = await _open();
    final rows = await db.query('riwaya');
    final list = rows.map(Riwaya.fromMap).toList();
    const preferredOrder = ['warsh', 'qalun', 'shuba', 'bazzi', 'susi', 'hafs'];
    list.sort((a, b) {
      final ia = preferredOrder.indexOf(a.id);
      final ib = preferredOrder.indexOf(b.id);
      final ra = ia < 0 ? 999 : ia;
      final rb = ib < 0 ? 999 : ib;
      return ra.compareTo(rb);
    });
    return list;
  }

  Future<Riwaya?> getRiwaya(String id) async {
    final db = await _open();
    final rows =
        await db.query('riwaya', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Riwaya.fromMap(rows.first);
  }

  Future<List<Surah>> getSurahs(String riwaya) async {
    final db = await _open();
    final rows = await db.query(
      'surah',
      where: 'riwaya = ?',
      whereArgs: [riwaya],
      orderBy: 'n ASC',
    );
    return rows.map(Surah.fromMap).toList();
  }

  Future<Surah?> getSurah(String riwaya, int surahNumber) async {
    final db = await _open();
    final rows = await db.query(
      'surah',
      where: 'riwaya = ? AND n = ?',
      whereArgs: [riwaya, surahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Surah.fromMap(rows.first);
  }

  /// آيات السورة مرتبة بـ id كما هو مطلوب لضمان سلامة الترتيب.
  Future<List<Verse>> getVerses(String riwaya, int surahNumber) async {
    final db = await _open();
    final rows = await db.query(
      'verse',
      where: 'riwaya = ? AND surah = ?',
      whereArgs: [riwaya, surahNumber],
      orderBy: 'id ASC',
    );
    return rows.map(Verse.fromMap).toList();
  }

  /// جميع آيات الرواية مرتبة بـ id للتنقل التلقائي المستمر بين السور.
  Future<List<Verse>> getAllVerses(String riwaya) async {
    final db = await _open();
    final rows = await db.query(
      'verse',
      where: 'riwaya = ?',
      whereArgs: [riwaya],
      orderBy: 'id ASC',
    );
    return rows.map(Verse.fromMap).toList();
  }

  /// أسطر صفحة المصحف كما وردت في page_line بدون أي تعديل.
  Future<List<PageLine>> getPageLines(String riwaya, int page) async {
    final db = await _open();
    final rows = await db.query(
      'page_line',
      where: 'riwaya = ? AND page = ?',
      whereArgs: [riwaya, page],
      orderBy: 'line ASC',
    );
    return rows.map(PageLine.fromMap).toList();
  }

  /// إيجاد أول آية في صفحة معينة (مفيد عند التبديل من رواية لأخرى).
  Future<Verse?> getFirstVerseOnPage(String riwaya, int page) async {
    final db = await _open();
    final rows = await db.query(
      'verse',
      where: 'riwaya = ? AND page = ?',
      whereArgs: [riwaya, page],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Verse.fromMap(rows.first);
  }

  /// البحث في الرواية المختارة فقط:
  /// بكلمة أو جزء آية (عبر searchKey وعمود key) أو اسم سورة أو رقم سورة أو رقم آية.
  Future<({List<Surah> surahs, List<SearchResultItem> verses})> search(
    String riwaya,
    String rawQuery,
  ) async {
    final q = rawQuery.trim();
    if (q.isEmpty) {
      return (surahs: <Surah>[], verses: <SearchResultItem>[]);
    }

    final db = await _open();
    final allSurahs = await getSurahs(riwaya);
    final surahNames = {for (final s in allSurahs) s.n: s.name};

    final normalizedDigits = _toWesternDigits(q);
    final asInt = int.tryParse(normalizedDigits);

    final matchedSurahs = <Surah>[];
    final matchedVerses = <SearchResultItem>[];

    if (asInt != null) {
      if (asInt >= 1 && asInt <= 114) {
        matchedSurahs.addAll(allSurahs.where((s) => s.n == asInt));
      }
      final vRows = await db.query(
        'verse',
        where: 'riwaya = ? AND ayah = ?',
        whereArgs: [riwaya, asInt],
        orderBy: 'id ASC',
        limit: 150,
      );
      for (final row in vRows) {
        final v = Verse.fromMap(row);
        matchedVerses.add(
          SearchResultItem(verse: v, surahName: surahNames[v.surah] ?? ''),
        );
      }
      return (surahs: matchedSurahs, verses: matchedVerses);
    }

    final key = searchKey(q);
    if (key.isEmpty) {
      return (surahs: <Surah>[], verses: <SearchResultItem>[]);
    }

    for (final s in allSurahs) {
      if (searchKey(s.name).contains(key)) {
        matchedSurahs.add(s);
      }
    }

    final rows = await db.query(
      'verse',
      where: 'riwaya = ? AND key LIKE ?',
      whereArgs: [riwaya, '%$key%'],
      orderBy: 'id ASC',
    );
    for (final row in rows) {
      final v = Verse.fromMap(row);
      matchedVerses.add(
        SearchResultItem(verse: v, surahName: surahNames[v.surah] ?? ''),
      );
    }

    return (surahs: matchedSurahs, verses: matchedVerses);
  }

  String _toWesternDigits(String input) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final ch in input.runes) {
      final c = String.fromCharCode(ch);
      final ai = arabic.indexOf(c);
      final pi = persian.indexOf(c);
      if (ai >= 0) {
        buffer.write(ai);
      } else if (pi >= 0) {
        buffer.write(pi);
      } else {
        buffer.write(c);
      }
    }
    return buffer.toString();
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
