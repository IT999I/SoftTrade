import 'dart:math' as math;

import 'package:crypto_signals/core.dart';

/// Синтетические 5-минутные свечи: синусоида с трендом и шумом, фиксированный seed.
List<Candle> synthCandles(int n, {int seed = 7, double start = 100, int tfMin = 5, int t0 = 1764547200000}) {
  final rnd = math.Random(seed);
  final out = <Candle>[];
  var prev = start;
  for (var i = 0; i < n; i++) {
    final drift = math.sin(i / 40) * 0.6 + math.sin(i / 7) * 0.25 + (rnd.nextDouble() - 0.5) * 0.8;
    final o = prev;
    final c = o + drift;
    final h = math.max(o, c) + rnd.nextDouble() * 0.5;
    final l = math.min(o, c) - rnd.nextDouble() * 0.5;
    out.add(Candle(t0 + i * tfMin * 60000, o, h, l, c, 100 + rnd.nextDouble() * 50));
    prev = c;
  }
  return out;
}
