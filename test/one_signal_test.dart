import 'package:crypto_signals/core.dart';
import 'package:crypto_signals/smc/smc_engine.dart';
import 'package:crypto_signals/smc_indicators/one_signal.dart';
import 'package:crypto_signals/smc_indicators/smc_signal.dart';
import 'package:flutter_test/flutter_test.dart';

const n = 100;

/// Ровные свечи вокруг 101, последняя закрылась на 101.
List<Candle> flat({double p = 101}) =>
    List.generate(n, (i) => Candle(i * 300000, p, p + 0.5, p - 0.5, p, 100));

Smc smcWith({required List<Hunt> hunts, int dBias = 1, double atr = 1}) => Smc()
  ..atr = atr
  ..dBias = dBias
  ..hunts = hunts;

final london = DateTime.utc(2026, 12, 8, 7, 0); // вторник 10:00 по UTC+3
final asia = DateTime.utc(2026, 12, 8, 2, 0); // вторник 05:00 по UTC+3
final saturday = DateTime.utc(2026, 12, 12, 7, 0); // суббота 10:00 по UTC+3

Hunt lowHunt(int i, {double extreme = 99}) => Hunt(i, -1, 100, extreme, false, 'EQL');
Hunt highHunt(int i, {double extreme = 103}) => Hunt(i, -1, 102, extreme, true, 'EQH');

OneSignal strict({
  required Smc smc,
  Confirm conf = const Confirm(1, 2, 0, 1),
  DateTime? at,
  bool sessionsApply = true,
}) =>
    evalStrict(cs: flat(), smc: smc, conf: conf, atUtc: at ?? london, sessionsApply: sessionsApply, rr: 1.5);

SmartSignal smart({int dir = 1, int grade = 2}) =>
    SmartSignal(dir, dir, grade, 80, const [], 101, 99, 104, 106, 'src', 3, setup: 'Ретест ордер-блока');

void main() {
  group('evalStrict', () {
    test('long: all four conditions met gives a signal with stop beyond the sweep', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5)]));
      expect(s.mode, SignalMode.strict);
      expect(s.dir, 1);
      expect(s.checks.length, 4);
      expect(s.checks.every((c) => c.ok), isTrue);
      expect(s.entry, 101);
      expect(s.stop, closeTo(98.9, 1e-9));
      expect(s.tp, closeTo(101 + 2.1 * 1.5, 1e-9));
    });

    test('no stop hunt means no signal and the first check fails', () {
      final s = strict(smc: smcWith(hunts: []));
      expect(s.dir, 0);
      expect(s.checks[0].ok, isFalse);
    });

    test('hunt older than 12 candles is ignored', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 13)]));
      expect(s.dir, 0);
      expect(s.checks[0].ok, isFalse);
    });

    test('bos before the hunt does not count', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 3)]), conf: const Confirm(1, 8, 0, 1));
      expect(s.dir, 0);
      expect(s.checks[1].ok, isFalse);
    });

    test('against the daily trend gives no signal', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5)], dBias: -1));
      expect(s.dir, 0);
      expect(s.checks[2].ok, isFalse);
    });

    test('Asia session gives no signal', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5)]), at: asia);
      expect(s.dir, 0);
      expect(s.checks[3].ok, isFalse);
    });

    test('Saturday gives no signal even in London hours', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5)]), at: saturday);
      expect(s.dir, 0);
      expect(s.checks[3].ok, isFalse);
    });

    test('on timeframes above 1h the Killzone check is skipped', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5)]), at: asia, sessionsApply: false);
      expect(s.checks[3].ok, isTrue);
      expect(s.dir, 1);
    });

    test('stop farther than 3.5 ATR gives no signal and says why', () {
      final s = strict(smc: smcWith(hunts: [lowHunt(n - 5, extreme: 96)]));
      expect(s.dir, 0);
      expect(s.note, contains('3.5 ATR'));
    });

    test('short mirrors long', () {
      final s = strict(smc: smcWith(hunts: [highHunt(n - 5)], dBias: -1), conf: const Confirm(-1, 2, 0, 1));
      expect(s.dir, -1);
      expect(s.stop, closeTo(103.1, 1e-9));
      expect(s.tp, closeTo(101 - 2.1 * 1.5, 1e-9));
    });

    test('far target is the nearest liquidity beyond 1R', () {
      final sm = smcWith(hunts: [lowHunt(n - 5)])
        ..bsl = [Liq('EQH', 102, true, 0, 1), Liq('PDH', 105, true, 0, 0), Liq('PWH', 104, true, 0, 0)];
      final s = strict(smc: sm);
      expect(s.tpLiq, 104);
    });
  });

  group('fromSmart', () {
    test('history not ready means no signal', () {
      final s = fromSmart(smart(), wins: null, losses: null, threshold: 90);
      expect(s.mode, SignalMode.filter);
      expect(s.dir, 0);
      expect(s.note, contains('Проверяю историю'));
    });

    test('fewer than 10 decided trades means no signal', () {
      final s = fromSmart(smart(), wins: 9, losses: 0, threshold: 90);
      expect(s.dir, 0);
      expect(s.note, contains('Мало данных'));
    });

    test('9 of 10 at threshold 90 passes and keeps the smart levels', () {
      final s = fromSmart(smart(), wins: 9, losses: 1, threshold: 90);
      expect(s.dir, 1);
      expect(s.entry, 101);
      expect(s.stop, 99);
      expect(s.tp, 104);
      expect(s.tpLiq, 106);
      expect(s.checks.every((c) => c.ok), isTrue);
    });

    test('filter check does not name the smart setup type', () {
      final s = fromSmart(smart(), wins: 9, losses: 1, threshold: 90);
      expect(s.checks[0].text, 'Сильный умный сигнал');
    });

    test('history impossible is said instead of checking', () {
      final s = fromSmart(smart(), wins: null, losses: null, threshold: 90, histUnavailable: true);
      expect(s.dir, 0);
      expect(s.note, contains('Мало свечей'));
    });

    test('8 of 10 at threshold 90 is filtered out', () {
      final s = fromSmart(smart(), wins: 8, losses: 2, threshold: 90);
      expect(s.dir, 0);
      expect(s.checks[1].ok, isFalse);
    });

    test('8 of 10 passes at threshold 80', () {
      expect(fromSmart(smart(), wins: 8, losses: 2, threshold: 80).dir, 1);
    });

    test('moderate smart signal is not shown', () {
      final s = fromSmart(smart(grade: 1), wins: 10, losses: 0, threshold: 90);
      expect(s.dir, 0);
      expect(s.checks[0].ok, isFalse);
      expect(s.lean, 1);
    });
  });

  group('simulateTrade', () {
    List<Candle> after(List<Candle> next) =>
        [Candle(0, 100, 100.2, 99.8, 100, 1), ...next];

    test('target first gives a win worth rr', () {
      final r = simulateTrade(after([Candle(1, 100, 101.6, 99.5, 101, 1)]), 0, 1, 100, 99, 101.5, 1.5);
      expect(r.outcome, 1);
      expect(r.r, 1.5);
    });

    test('stop and target in the same candle counts as the stop', () {
      final r = simulateTrade(after([Candle(1, 100, 101.6, 98.9, 101, 1)]), 0, 1, 100, 99, 101.5, 1.5);
      expect(r.outcome, -1);
      expect(r.r, -1);
    });

    test('exit is the candle where the trade closed', () {
      final win = simulateTrade(after([Candle(1, 100, 101.6, 99.5, 101, 1)]), 0, 1, 100, 99, 101.5, 1.5);
      expect(win.exit, 1);
      final cs = after(List.generate(60, (i) => Candle(i + 1, 100, 100.4, 99.6, 100.2, 1)));
      expect(simulateTrade(cs, 0, 1, 100, 99, 101.5, 1.5).exit, 48);
    });

    test('neither within maxBars is a timeout valued at the last close', () {
      final cs = after(List.generate(60, (i) => Candle(i + 1, 100, 100.4, 99.6, 100.2, 1)));
      final r = simulateTrade(cs, 0, 1, 100, 99, 101.5, 1.5);
      expect(r.outcome, 0);
      expect(r.r, closeTo(0.2, 1e-9));
    });

    test('short wins when price falls to the target', () {
      final r = simulateTrade(after([Candle(1, 100, 100.5, 98.4, 98.6, 1)]), 0, -1, 100, 101, 98.5, 1.5);
      expect(r.outcome, 1);
    });
  });
}
