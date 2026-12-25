/// مفتاح للبحث فقط (لا يُعرض أبداً). يطابق search_key() في tools/build_db.py حرفياً.
String searchKey(String input) {
  var s = input
      .replaceAll('\u0648\u0670', '\u0627') // صلوٰة، زكوٰة
      .replaceAll(RegExp(r'[^\u0621-\u064A\u0671\u06D2 ]'), '')
      .replaceAll('\u0640', '')
      .replaceAll(RegExp('[ىےئ]'), 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[اأإآٱء]'), '')
      .replaceAll(RegExp('ل+'), 'ل');
  s = s.split(' ').where((w) => w.isNotEmpty).join(' ');
  return s.replaceAllMapped(RegExp('(^| )ي '), (m) => '${m[1]}ي');
}
