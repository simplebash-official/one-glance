// Counting a photo must never block the UI isolate: the models run on their own isolate, so a timer
// on the UI isolate keeps firing on time (a 0.2 s GPU run on the UI isolate made it 0.2 s late).
//
// Frames can still wait for the GPU while the model uses it (about 70 ms, two or three times a
// photo on a Pixel 9a). That is the GPU being shared, not the app, so it is printed, not failed.
import 'dart:async';
import 'dart:ui';

import 'package:card304/detector.dart';
import 'package:card304/model_store.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the UI isolate stays free while the four photos are counted', (
    tester,
  ) async {
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    final models = await ModelStore.open();
    await models.download((_) {});
    final detector = await Detector.load(models);
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: CircularProgressIndicator())),
    );
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> batch) => timings.addAll(batch);
    SchedulerBinding.instance.addTimingsCallback(collect);
    const tick = Duration(milliseconds: 8);
    final clock = Stopwatch()..start();
    var last = 0;
    var worstLateMs = 0.0;
    final ticker = Timer.periodic(tick, (_) {
      final now = clock.elapsedMicroseconds;
      final late = (now - last) / 1000 - tick.inMilliseconds;
      if (late > worstLateMs) worstLateMs = late;
      last = now;
    });
    for (final name in ['1.png', '2.webp', '3.webp', '4.webp']) {
      final data = await rootBundle.load('test_assets/$name');
      final photo = await DecodedPhoto.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      await detector.detect(photo.rgba, photo.width, photo.height).last;
    }
    ticker.cancel();
    // Frame timings are reported in batches; give the last batch time to arrive.
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);

    final starts = [
      for (final t in timings) t.timestampInMicroseconds(FramePhase.vsyncStart),
    ]..sort();
    final gaps = [
      for (var i = 1; i < starts.length; i++)
        (starts[i] - starts[i - 1]) / 1000,
    ]..sort();
    expect(gaps.length, greaterThan(30));
    double at(double q) => gaps[((gaps.length - 1) * q).round()];
    // ignore: avoid_print
    print(
      'FRAMES ${gaps.length + 1} frames, gap p50 ${at(0.5).toStringAsFixed(1)} ms, '
      'p99 ${at(0.99).toStringAsFixed(1)} ms, worst ${gaps.last.toStringAsFixed(1)} ms; '
      'UI isolate worst ${worstLateMs.toStringAsFixed(1)} ms late',
    );
    expect(worstLateMs, lessThan(50));
  });
}
