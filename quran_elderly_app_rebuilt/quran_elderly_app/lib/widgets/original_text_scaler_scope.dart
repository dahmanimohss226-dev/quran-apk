import 'package:flutter/widgets.dart';

/// Keeps the platform text scale available for Quran text while the rest of
/// the interface is capped for small screens.
class OriginalTextScalerScope extends InheritedWidget {
  const OriginalTextScalerScope({
    super.key,
    required this.textScaler,
    required super.child,
  });

  final TextScaler textScaler;

  static TextScaler? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OriginalTextScalerScope>()?.textScaler;

  @override
  bool updateShouldNotify(OriginalTextScalerScope oldWidget) =>
      textScaler != oldWidget.textScaler;
}
