import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quran_models.dart';

/// حفظ موضع القراءة منفصلاً لكل رواية لأن ترقيم الآيات يختلف بينها.
/// يحفظ تلقائياً بعد استقرار ثانيتين، وعند خروج التطبيق للخلفية أو مغادرة الشاشة.
/// العلامة اليدوية («احفظ موضعي») مستقلة تماماً عن الحفظ التلقائي.
class ProgressStore {
  Timer? _timer;
  Future<void> Function()? _pending;

  /// يُستدعى عند التمرير أو تغيير الصفحة: يحفظ بعد استقرار القارئ ثانيتين.
  void schedule(String riwaya, ReadingPosition position) {
    _timer?.cancel();
    _pending = () => _write('auto_$riwaya', position);
    _timer = Timer(const Duration(seconds: 2), () {
      flush();
    });
  }

  /// يحفظ الموضع المعلق فوراً (عند الخروج للخلفية أو إغلاق الشاشة).
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final job = _pending;
    _pending = null;
    if (job != null) {
      await job();
    }
  }

  /// زر «احفظ موضعي»: علامة يدوية مستقلة لا يغيرها التمرير.
  Future<void> saveBookmark(String riwaya, ReadingPosition position) =>
      _write('mark_$riwaya', position);

  Future<void> saveLastNow(String riwaya, ReadingPosition position) {
    _timer?.cancel();
    _timer = null;
    _pending = null;
    return _write('auto_$riwaya', position);
  }

  Future<ReadingPosition?> last(String riwaya) => _read('auto_$riwaya');

  Future<ReadingPosition?> bookmark(String riwaya) => _read('mark_$riwaya');

  Future<void> _write(String key, ReadingPosition position) async {
    final prefs = await SharedPreferences.getInstance();
    // كتابة واحدة ذرية تحتوي السورة والآية والصفحة ومعرف الآية إن وجد.
    await prefs.setString(key, position.encode());
  }

  Future<ReadingPosition?> _read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return ReadingPosition.tryDecode(prefs.getString(key));
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
