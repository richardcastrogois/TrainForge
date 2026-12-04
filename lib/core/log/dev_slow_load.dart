/// Test switch for loading states: build with
/// `--dart-define=TF_SLOW_LOAD_MS=5000` and every read (API and local
/// databases) waits that long first, so the skeletons and their change
/// into content can be seen on a real phone. Off (0) in every normal build.
const slowLoadMs = int.fromEnvironment('TF_SLOW_LOAD_MS');

/// Waits [slowLoadMs] when the switch is on; returns at once otherwise.
Future<void> devSlowLoad() => slowLoadMs > 0
    ? Future<void>.delayed(const Duration(milliseconds: slowLoadMs))
    : Future<void>.value();

/// [read] after [devSlowLoad].
Future<T> slowRead<T>(Future<T> Function() read) async {
  await devSlowLoad();
  return read();
}
