import 'dart:async';

/// Performance sweeps only, built with `--dart-define=TF_FRAME_LOG=true`:
/// [perfMark] writes named moments to logcat with the time since start, and
/// a 50 ms heartbeat reports when the Dart UI isolate was blocked (a late
/// tick means synchronous work held it). Off in normal builds.
const perfTraceOn = bool.fromEnvironment('TF_FRAME_LOG');

final _clock = Stopwatch();
String _last = 'start';

void perfStart() {
  if (!perfTraceOn) return;
  _clock.start();
  var expected = 50;
  Timer.periodic(const Duration(milliseconds: 50), (_) {
    final now = _clock.elapsedMilliseconds;
    final late = now - expected;
    if (late > 100) {
      // ignore: avoid_print
      print('TF_BLOCK ${late}ms at ${now}ms after "$_last"');
    }
    expected = now + 50;
  });
}

void perfMark(String label) {
  if (!perfTraceOn) return;
  _last = label;
  // ignore: avoid_print
  print('TF_MARK ${_clock.elapsedMilliseconds}ms $label');
}

/// Runs [work] and marks its start and end.
Future<T> perfSpan<T>(String label, Future<T> Function() work) async {
  perfMark('$label:start');
  try {
    return await work();
  } finally {
    perfMark('$label:end');
  }
}
