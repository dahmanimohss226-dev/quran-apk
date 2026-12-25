import 'package:flutter_test/flutter_test.dart';
import 'package:quran_elderly_app/services/search_key.dart';

void main() {
  test('searchKey matches Python build_db.py output for key Quran terms', () {
    expect(searchKey('الصلاة'), 'لصله');
    expect(searchKey('الصلوٰة'), 'لصله');
    expect(searchKey('يا أيها الذين آمنوا'), 'ييه لذين منو');
    expect(searchKey('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ'),
        searchKey('بسم الله الرحمن الرحيم'));
  });
}
