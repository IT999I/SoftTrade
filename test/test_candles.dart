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

/// Сценарий строгого сетапа LONG на 5м: плавный рост, минимум 98.0 (свинг), максимум 101.0,
/// прокол минимума с возвратом (low 97.9, close 98.4) и пробой максимума закрытием 101.1.
/// Свеча пробоя закрывается во вторник 2025-12-02 в 07:30 UTC (10:30 по UTC+3, Лондон).
/// Возвращает свечи и индекс свечи прокола; после пробоя - ещё [after] свечей плавного роста.
({List<Candle> cs, int sweep, int bos}) sweepScenario({int after = 30}) {
  const tf = 300000;
  final out = <Candle>[];
  var prev = 90.0;
  for (var k = 0; k < 400; k++) {
    final c = 90 + k * 0.025 + (k.isEven ? 0.3 : -0.3);
    out.add(Candle(0, prev, math.max(prev, c) + 0.7, math.min(prev, c) - 0.7, c, 100));
    prev = c;
  }
  const tail = <List<double>>[
    [100.0, 100.2, 99.3, 99.5],
    [99.5, 99.7, 98.8, 99.0],
    [99.0, 99.2, 98.4, 98.6],
    [98.6, 98.9, 98.0, 98.7], // свинг-минимум 98.0
    [98.7, 99.4, 98.5, 99.3],
    [99.3, 100.0, 99.1, 99.9],
    [99.9, 100.6, 99.7, 100.5],
    [100.5, 101.0, 100.2, 100.4], // максимум 101.0
    [100.4, 100.6, 99.8, 99.9],
    [99.9, 100.1, 99.3, 99.4],
    [99.4, 99.6, 98.8, 98.9],
    [98.9, 99.1, 98.3, 98.5],
    [98.5, 98.7, 97.9, 98.4], // прокол 98.0 с возвратом
    [98.4, 99.5, 98.3, 99.4],
    [99.4, 100.4, 99.3, 100.3],
    [100.3, 101.3, 100.2, 101.1], // закрытие выше 101.0 - слом структуры
  ];
  for (final t in tail) {
    out.add(Candle(0, t[0], t[1], t[2], t[3], 120));
  }
  final sweep = out.length - 4, bos = out.length - 1;
  var p = 101.1;
  for (var k = 0; k < after; k++) {
    final c = p + 0.05;
    out.add(Candle(0, p, c + 0.3, p - 0.3, c, 100));
    p = c;
  }
  // время: свеча пробоя открывается в 07:25 UTC вторника
  final bosOpen = DateTime.utc(2025, 12, 2, 7, 25).millisecondsSinceEpoch;
  for (var k = 0; k < out.length; k++) {
    out[k].t = bosOpen + (k - bos) * tf;
  }
  return (cs: out, sweep: sweep, bos: bos);
}
