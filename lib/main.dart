//lib/main.dart
import 'package:trainforge/core/log/perf_trace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'dart:async';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app.dart';
import 'core/log/app_logger.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], license);
  });
  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.error('FlutterError capturado', tag: 'APP');
  };

  AppLogger.info('Inicializando app', tag: 'APP');

  WidgetsFlutterBinding.ensureInitialized();
  perfStart();
  perfMark('main');
  // Performance sweeps only (--dart-define=TF_FRAME_LOG=true): every frame
  // slower than 16 ms is written to logcat with its build and raster time.
  if (const bool.fromEnvironment('TF_FRAME_LOG')) {
    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final t in timings) {
        if (t.totalSpan.inMicroseconds > 16667) {
          // ignore: avoid_print
          print(
            'TF_FRAME build=${t.buildDuration.inMilliseconds} '
            'raster=${t.rasterDuration.inMilliseconds} '
            'total=${t.totalSpan.inMilliseconds}',
          );
        }
      }
    });
  }
  // Warms the Liquid Glass shaders without delaying the first frame.
  unawaited(LiquidGlassWidgets.initialize(enablePerformanceMonitor: false));
  runApp(const TrainForgeApp());
}
