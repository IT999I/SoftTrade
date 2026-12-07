import 'package:crypto_signals/core.dart';
import 'package:crypto_signals/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_candles.dart';

void main() {
  test('computeInd returns series as long as the candle list', () {
    final cs = synthCandles(300);
    final d = computeInd(cs);
    expect(d.e200.length, 300);
    expect(d.rsi.length, 300);
    expect(d.atr.length, 300);
  });

  test('synthCandles are well formed', () {
    final cs = synthCandles(50);
    for (final Candle c in cs) {
      expect(c.h >= c.o && c.h >= c.c && c.l <= c.o && c.l <= c.c, isTrue);
    }
  });
}
