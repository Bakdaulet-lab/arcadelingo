import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Screen-relative gravity, in g. Lowering the right edge is positive.
/// A single broadcast subscription lets the native sensor stop between rounds.
final Stream<double>? phoneTilt =
    !kIsWeb && (Platform.isAndroid || Platform.isIOS)
        ? const EventChannel('arcadelingo/phone_tilt')
            .receiveBroadcastStream()
            .where((sample) => sample is double && sample.isFinite)
            .cast<double>()
        : null;
