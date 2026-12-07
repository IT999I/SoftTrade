import 'dart:ui' as ui;

import 'package:crypto_signals/candle_info.dart';
import 'package:crypto_signals/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String two(int v) => v.toString().padLeft(2, '0');

void main() {
  group('candleIndexAt', () {
    // ширина 758 => область свечей 700, при 70 видимых свечах каждая шириной 10
    test('maps x to the candle under the finger', () {
      expect(candleIndexAt(5, 758, 100, 70, 0), 30);
      expect(candleIndexAt(695, 758, 100, 70, 0), 99);
    });

    test('tap on the price axis selects the last visible candle', () {
      expect(candleIndexAt(740, 758, 100, 70, 0), 99);
    });

    test('tap left of the chart selects nothing', () {
      expect(candleIndexAt(-1, 758, 100, 70, 0), isNull);
    });

    test('no candles selects nothing', () {
      expect(candleIndexAt(5, 758, 0, 70, 0), isNull);
    });

    test('scrolled back by 10 candles shifts the index', () {
      expect(candleIndexAt(5, 758, 100, 70, 10), 20);
    });

    test('fewer candles than the visible count starts at the first candle', () {
      expect(candleIndexAt(5, 758, 30, 70, 0), 0);
      expect(candleIndexAt(690, 758, 30, 70, 0), 29);
    });
  });

  test('candleChangePct is open-to-close change in percent', () {
    expect(candleChangePct(Candle(0, 100, 110, 95, 105, 1)), closeTo(5, 1e-9));
    expect(candleChangePct(Candle(0, 100, 101, 90, 98, 1)), closeTo(-2, 1e-9));
  });

  test('candleRangePct is low-to-high range in percent', () {
    expect(candleRangePct(Candle(0, 100, 110, 95, 105, 1)), closeTo(15.789, 1e-3));
  });

  group('candleTimeLabel', () {
    test('intraday shows local date and time', () {
      final t = DateTime.utc(2026, 12, 7, 11, 35).millisecondsSinceEpoch;
      final l = DateTime.fromMillisecondsSinceEpoch(t);
      expect(candleTimeLabel(t, '5'), '${two(l.day)}.${two(l.month)} ${two(l.hour)}:${two(l.minute)}');
    });

    test('daily shows the candle date', () {
      expect(candleTimeLabel(DateTime.utc(2026, 12, 7).millisecondsSinceEpoch, 'D'), '07.12.2026');
    });

    test('weekly shows the week start', () {
      expect(candleTimeLabel(DateTime.utc(2026, 12, 7).millisecondsSinceEpoch, 'W'), 'неделя с 07.12.2026');
    });

    test('monthly shows month and year', () {
      expect(candleTimeLabel(DateTime.utc(2026, 12, 1).millisecondsSinceEpoch, 'M'), 'декабрь 2026');
    });
  });

  test('candleIdxByT finds a candle by its open time', () {
    final cs = List.generate(10, (i) => Candle(1000 + i * 300, 1, 1, 1, 1, 1));
    expect(candleIdxByT(cs, 1000 + 7 * 300), 7);
    expect(candleIdxByT(cs, 1001), -1);
  });

  test('paintCandleInfo draws without errors', () {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    paintCandleInfo(canvas,
        size: const Size(400, 300),
        c: Candle(DateTime.utc(2026, 12, 7, 11).millisecondsSinceEpoch, 100, 103, 99, 102, 1),
        x: 120,
        y: (p) => 300 - (p - 95) * 30,
        cw: 342,
        tf: '15',
        signalLine: 'Сигнал LONG: дошёл до цели');
    expect(rec.endRecording(), isNotNull);
  });
}
