import 'package:crypto_signals/core.dart';
import 'package:crypto_signals/main.dart';
import 'package:crypto_signals/signal_notifier.dart';
import 'package:crypto_signals/smc_indicators/one_signal.dart';
import 'package:crypto_signals/smc_indicators/smc_buysell.dart';
import 'package:crypto_signals/smc_indicators/smc_signal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_candles.dart';

/// Растущие дневные свечи до начала 5-минутных: старший тренд вверх.
List<Candle> dailyUp(int t0, {int days = 60}) => List.generate(days, (k) {
      final p = 80 + k * 0.4;
      return Candle(t0 - (days - k) * 86400000, p, p + 1, p - 1, p + 0.3, 1000);
    });

SmartSignal strongLong() => SmartSignal(1, 1, 2, 80, const [], 101, 99, 104, null, 'src', 3, setup: 'Ретест ордер-блока');

SignalHist histWith(int wins, int losses) {
  final st = SmartStats()
    ..wins = wins
    ..losses = losses
    ..n = wins + losses;
  return SignalHist({SignalMode.strict: SmartStats(), SignalMode.filter: st},
      {SignalMode.strict: <SmartMark>[], SignalMode.filter: <SmartMark>[]}, 1, 'BTCUSDT', '5', 1.5);
}

void main() {
  test('evalPoint on too few candles gives no signal in both modes', () {
    final p = evalPoint(synthCandles(150), const [], '5', 1.5);
    expect(p.smart.dir, 0);
    expect(p.strict.dir, 0);
  });

  test('runHistory counts both modes and every mark is a counted trade', () async {
    final cs = synthCandles(1200);
    final h = await runHistory(cs, dailyUp(cs.first.t), '5', 'TESTUSDT', 1.5, (_) {});
    expect(h.evals, greaterThan(0));
    for (final m in SignalMode.values) {
      final st = h.stats[m]!;
      expect(st.n, h.marks[m]!.length);
      expect(st.wins + st.losses + st.timeouts, st.n);
    }
    // ignore: avoid_print
    print('marks: strict ${h.marks[SignalMode.strict]!.length}, filter ${h.marks[SignalMode.filter]!.length}, evals ${h.evals}');
  });

  test('filter history ignores moderate smart signals', () async {
    SignalPoint moderate(List<Candle> all, List<Candle> d, String tf, double rr, {DateTime? at}) => SignalPoint(
        SmartSignal(1, 1, 1, 60, const [], all[all.length - 2].c, all[all.length - 2].c - 1, all[all.length - 2].c + 1.5,
            null, '', 2),
        OneSignal.none(SignalMode.strict));
    final h = await runHistory(synthCandles(800), const [], '5', 'TESTUSDT', 1.5, (_) {}, eval: moderate);
    expect(h.evals, greaterThan(0));
    expect(h.stats[SignalMode.filter]!.n, 0);
  });

  test('filter history records strong smart signals', () async {
    SignalPoint strong(List<Candle> all, List<Candle> d, String tf, double rr, {DateTime? at}) => SignalPoint(
        SmartSignal(1, 1, 2, 90, const [], all[all.length - 2].c, all[all.length - 2].c - 1, all[all.length - 2].c + 1.5,
            null, '', 3),
        OneSignal.none(SignalMode.strict));
    final h = await runHistory(synthCandles(800), const [], '5', 'TESTUSDT', 1.5, (_) {}, eval: strong);
    expect(h.stats[SignalMode.filter]!.n, greaterThan(0));
    expect(h.stats[SignalMode.strict]!.n, 0);
    expect(h.marks[SignalMode.filter]!.every((m) => m.dir == 1), isTrue);
  });

  test('strict setup fires on a built liquidity sweep scenario', () {
    final sc = sweepScenario();
    final upToBos = sc.cs.sublist(0, sc.bos + 2); // + формирующаяся свеча
    final at = DateTime.fromMillisecondsSinceEpoch(sc.cs[sc.bos].t + 300000, isUtc: true);
    final p = evalPoint(upToBos, dailyUp(sc.cs.first.t), '5', 1.5, at: at);
    expect(p.strict.checks.map((c) => c.ok).toList(), [true, true, true]);
    expect(p.strict.dir, 1);
    expect(p.strict.stop, lessThan(97.9));
    expect(p.strict.entry, 101.1);
  });

  test('runHistory finds the strict signal in the scenario', () async {
    final sc = sweepScenario();
    final h = await runHistory(sc.cs, dailyUp(sc.cs.first.t), '5', 'TESTUSDT', 1.5, (_) {});
    final m = h.marks[SignalMode.strict]!;
    expect(m, isNotEmpty);
    expect(m.first.dir, 1);
    expect(m.first.t, greaterThanOrEqualTo(sc.cs[sc.bos].t));
    expect(m.first.t, lessThan(sc.cs[sc.sweep + 12].t));
  });

  test('strict setup is shown on the same scenario at night', () {
    final sc = sweepScenario();
    final upToBos = sc.cs.sublist(0, sc.bos + 2);
    final night = DateTime.utc(2025, 12, 2, 22, 0);
    expect(evalPoint(upToBos, dailyUp(sc.cs.first.t), '5', 1.5, at: night).strict.dir, 1);
  });

  test('live signal ignores the still-forming daily candle (same as history)', () {
    final sc = sweepScenario();
    final upToBos = sc.cs.sublist(0, sc.bos + 2);
    final at = DateTime.fromMillisecondsSinceEpoch(sc.cs[sc.bos].t + 300000, isUtc: true);
    final today = DateTime.utc(at.year, at.month, at.day).millisecondsSinceEpoch;
    // 60 закрытых растущих дней до сегодняшнего + сегодняшний день, который пока резко падает
    final daily = [
      for (var k = 60; k >= 1; k--) Candle(today - k * 86400000, 80 + (60 - k) * 0.4, 81 + (60 - k) * 0.4, 79 + (60 - k) * 0.4, 80.3 + (60 - k) * 0.4, 1000),
      Candle(today, 104, 104.5, 40, 40, 1000),
    ];
    final p = evalPoint(upToBos, daily, '5', 1.5, at: at);
    expect(p.strict.checks[2].ok, isTrue);
    expect(p.strict.dir, 1);
  });

  test('too few candles says how many there are', () {
    final p = evalPoint(synthCandles(150), const [], '5', 1.5);
    expect(p.strict.note, contains('150'));
  });

  test('pickSignal in filter mode says history is impossible when there are too few candles', () {
    final p = SignalPoint(strongLong(), OneSignal.none(SignalMode.strict));
    final s = pickSignal(p, SignalMode.filter, null, 90, histPossible: false);
    expect(s.dir, 0);
    expect(s.note, contains('Мало свечей'));
    expect(s.note, isNot(contains('Проверяю')));
  });

  test('history skips ahead until the previous trade is closed', () async {
    // сигнал на каждой точке, стоп и цель недостижимы: каждая сделка длится 48 свечей
    SignalPoint always(List<Candle> all, List<Candle> d, String tf, double rr, {DateTime? at}) {
      final c = all[all.length - 2].c;
      return SignalPoint(SmartSignal(1, 1, 2, 90, const [], c, c - 1000, c + 1500, null, '', 3),
          OneSignal(SignalMode.strict, 1, 1, c, c - 1000, c + 1500, null, const [], ''));
    }

    final cs = synthCandles(800);
    final h = await runHistory(cs, const [], '5', 'TESTUSDT', 1.5, (_) {}, eval: always);
    for (final m in SignalMode.values) {
      final ts = h.marks[m]!.map((x) => x.t).toList();
      expect(ts.length, greaterThan(2));
      for (var k = 1; k < ts.length; k++) {
        expect(ts[k] - ts[k - 1], greaterThanOrEqualTo(48 * 300000));
      }
    }
  });

  test('history note hides the percentage below 10 decided trades', () {
    SmartStats st(int w, int l) => SmartStats()
      ..wins = w
      ..losses = l
      ..n = w + l;
    expect(histNote(null), '');
    expect(histNote(st(1, 0)), isNot(contains('%')));
    expect(histNote(st(1, 0)), contains('мало данных'));
    expect(histNote(st(9, 1)), 'По истории: 90% из 10 сделок.');
  });

  test('pickSignal in filter mode without history gives no signal', () {
    final p = SignalPoint(strongLong(), OneSignal.none(SignalMode.strict));
    final s = pickSignal(p, SignalMode.filter, null, 90);
    expect(s.mode, SignalMode.filter);
    expect(s.dir, 0);
  });

  test('pickSignal in filter mode passes a strong signal with 9 of 10 at 90', () {
    final p = SignalPoint(strongLong(), OneSignal.none(SignalMode.strict));
    expect(pickSignal(p, SignalMode.filter, histWith(9, 1), 90).dir, 1);
    expect(pickSignal(p, SignalMode.filter, histWith(8, 2), 90).dir, 0);
  });

  test('pickSignal in strict mode returns the strict signal', () {
    final strict = OneSignal(SignalMode.strict, -1, -1, 101, 103, 98, null, const [], '');
    final p = SignalPoint(strongLong(), strict);
    expect(pickSignal(p, SignalMode.strict, histWith(0, 10), 90), same(strict));
  });

  test('old saved settings load with strict mode and threshold 90', () async {
    SharedPreferences.setMockInitialValues({'watch_min_grade': 1, 'watch_tf': '5'});
    final s = await WatchSettings.load();
    expect(s.mode, SignalMode.strict);
    expect(s.threshold, 90);
    expect(s.tf, '5');
  });

  test('mode and threshold survive save and load', () async {
    SharedPreferences.setMockInitialValues({});
    final s = WatchSettings()
      ..mode = SignalMode.filter
      ..threshold = 85;
    await s.save();
    final l = await WatchSettings.load();
    expect(l.mode, SignalMode.filter);
    expect(l.threshold, 85);
  });

  test('unknown saved threshold falls back to 90', () async {
    SharedPreferences.setMockInitialValues({'watch_threshold': 55});
    expect((await WatchSettings.load()).threshold, 90);
  });

  test('history depth is 60 days of candles', () {
    expect(histDepthFor('5'), 17280);
    expect(histDepthFor('15'), 5760);
    expect(histDepthFor('60'), 1440);
    expect(histPagesFor('5'), 19);
    expect(histPagesFor('15'), 7);
    expect(histPagesFor('60'), 3);
  });

  test('history covers the last 60 days', () async {
    final cs = synthCandles(20000);
    int? firstAt;
    SignalPoint rec(List<Candle> all, List<Candle> d, String tf, double rr, {DateTime? at}) {
      firstAt ??= at!.millisecondsSinceEpoch;
      return SignalPoint(SmartSignal.none, OneSignal.none(SignalMode.strict));
    }

    await runHistory(cs, const [], '5', 'TESTUSDT', 1.5, (_) {}, eval: rec);
    expect(firstAt, cs[20000 - 17280].t + 300000);
  });

  test('history on 3000 candles finishes in reasonable time', () async {
    final cs = synthCandles(3000, seed: 11);
    final sw = Stopwatch()..start();
    final h = await runHistory(cs, dailyUp(cs.first.t), '5', 'TESTUSDT', 1.5, (_) {});
    sw.stop();
    // ignore: avoid_print
    print('runHistory 3000 candles: ${sw.elapsedMilliseconds} ms, evals ${h.evals}');
    expect(h.evals, greaterThan(400));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
