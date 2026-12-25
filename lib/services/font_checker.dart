import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';

/// يتحقق من وجود ملف الخط الخاص بالرواية في assets/fonts/.
/// لا يُسمح أبداً باستخدام خط رواية لأخرى أو خط بديل للروايات العثمانية.
class FontChecker {
  FontChecker._();

  static const Map<String, String> _assetPaths = {
    'warsh': 'assets/fonts/warsh.otf',
    'qalun': 'assets/fonts/qalun.otf',
    'shuba': 'assets/fonts/shuba.otf',
    'bazzi': 'assets/fonts/bazzi.otf',
    'susi': 'assets/fonts/susi.otf',
  };

  static Set<String>? _cachedAssets;

  static String? expectedAssetPath(String riwayaId) => _assetPaths[riwayaId];

  static Future<Set<String>> _loadManifest() async {
    if (_cachedAssets != null) return _cachedAssets!;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _cachedAssets = manifest.listAssets().toSet();
    } catch (_) {
      try {
        final raw = await rootBundle.loadString('AssetManifest.json');
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _cachedAssets = map.keys.toSet();
      } catch (_) {
        _cachedAssets = <String>{};
      }
    }
    return _cachedAssets!;
  }

  /// يعيد true إذا كان الخط متوفراً أو إذا كانت الرواية إملائية لا تحتاج خطاً خاصاً (font == null).
  static Future<bool> isAvailableFor(Riwaya riwaya) async {
    if (riwaya.font == null || riwaya.font!.isEmpty) return true;
    final path = _assetPaths[riwaya.id];
    if (path == null) return false;
    final assets = await _loadManifest();
    return assets.contains(path);
  }
}
