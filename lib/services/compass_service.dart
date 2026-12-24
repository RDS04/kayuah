import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Menyediakan aliran sudut kompas perangkat (0..360 derajat dari utara)
/// secara real-time melalui sensor rotasi Android.
class CompassService {
  static const EventChannel _channel = EventChannel('com.kayuh.kayuh/compass');

  static Stream<double>? _cachedStream;

  static Stream<double> get headingStream {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream<double>.empty();
    }
    _cachedStream ??= _channel
        .receiveBroadcastStream()
        .map((event) => (event as num).toDouble())
        .handleError((_) {});
    return _cachedStream!;
  }
}
