import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_elderly_app/models/quran_models.dart';
import 'package:quran_elderly_app/services/progress_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ProgressStore isolates auto-save and manual bookmark per riwaya',
      () async {
    final store = ProgressStore();
    await store.saveLastNow(
        'warsh', const ReadingPosition(surah: 2, ayah: 15, page: 3, verseId: 22));
    await store.saveBookmark(
        'warsh', const ReadingPosition(surah: 18, ayah: 10, page: 294));
    await store.saveLastNow(
        'qalun', const ReadingPosition(surah: 36, ayah: 1, page: 440));

    final warshLast = await store.last('warsh');
    final warshMark = await store.bookmark('warsh');
    final qalunLast = await store.last('qalun');
    final qalunMark = await store.bookmark('qalun');

    expect(warshLast?.surah, 2);
    expect(warshLast?.ayah, 15);
    expect(warshLast?.page, 3);
    expect(warshLast?.verseId, 22);
    expect(warshMark?.surah, 18);
    expect(warshMark?.ayah, 10);
    expect(qalunLast?.surah, 36);
    expect(qalunMark, isNull);
  });

  test('ReadingPosition safely rejects malformed stored values', () {
    expect(ReadingPosition.tryDecode(null), isNull);
    expect(ReadingPosition.tryDecode(''), isNull);
    expect(ReadingPosition.tryDecode('abc:def'), isNull);
    expect(ReadingPosition.tryDecode('2'), isNull);
    expect(ReadingPosition.tryDecode('115:1:1'), isNull);
  });
}
