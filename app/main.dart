import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

void main() => runApp(const App());

const symbols = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'XRPUSDT', 'BNBUSDT', 'DOGEUSDT'];
const tfs = {'1 мин': '1', '5 мин': '5', '15 мин': '15', '1 час': '60'};
const maxCandles = 3000;

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Crypto Signals',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const HomePage(),
      );
}

class Candle {
  int t;
  double o, h, l, c, v;
  Candle(this.t, this.o, this.h, this.l, this.c, this.v);
}

// ================= Индикаторы =================
List<double> ema(List<double> x, int p) {
  if (x.isEmpty) return [];
  final k = 2 / (p + 1);
  final out = <double>[x[0]];
  for (var i = 1; i < x.length; i++) {
    out.add(x[i] * k + out[i - 1] * (1 - k));
  }
  return out;
}

List<double> smaSeries(List<double> v, int p) {
  final out = List<double>.filled(v.length, 0);
  double s = 0;
  for (var i = 0; i < v.length; i++) {
    s += v[i];
    if (i >= p) s -= v[i - p];
    out[i] = i >= p - 1 ? s / p : v[i];
  }
  return out;
}

List<double> rsiSeries(List<double> c, [int p = 14]) {
  final out = List<double>.filled(c.length, 50);
  if (c.length <= p) return out;
  double g = 0, l = 0;
  for (var i = 1; i <= p; i++) {
    final d = c[i] - c[i - 1];
    if (d >= 0) {
      g += d;
    } else {
      l -= d;
    }
  }
  g /= p;
  l /= p;
  out[p] = l == 0 ? 100 : 100 - 100 / (1 + g / l);
  for (var i = p + 1; i < c.length; i++) {
    final d = c[i] - c[i - 1];
    g = (g * (p - 1) + (d > 0 ? d : 0)) / p;
    l = (l * (p - 1) + (d < 0 ? -d : 0)) / p;
    out[i] = l == 0 ? 100 : 100 - 100 / (1 + g / l);
  }
  return out;
}

double _tr(List<Candle> cs, int i) => math.max(cs[i].h - cs[i].l,
    math.max((cs[i].h - cs[i - 1].c).abs(), (cs[i].l - cs[i - 1].c).abs()));

List<double> atrSeries(List<Candle> cs, [int p = 14]) {
  final out = List<double>.filled(cs.length, 0);
  if (cs.length <= p) return out;
  double a = 0;
  for (var i = 1; i <= p; i++) {
    a += _tr(cs, i);
  }
  a /= p;
  out[p] = a;
  for (var i = p + 1; i < cs.length; i++) {
    a = (a * (p - 1) + _tr(cs, i)) / p;
    out[i] = a;
  }
  return out;
}

List<double> adxSeries(List<Candle> cs, [int p = 14]) {
  final n = cs.length;
  final out = List<double>.filled(n, 0);
  if (n < 2 * p + 1) return out;
  double trS = 0, pS = 0, mS = 0;
  final dx = List<double>.filled(n, 0);
  for (var i = 1; i < n; i++) {
    final up = cs[i].h - cs[i - 1].h;
    final dn = cs[i - 1].l - cs[i].l;
    final pdm = (up > dn && up > 0) ? up : 0.0;
    final mdm = (dn > up && dn > 0) ? dn : 0.0;
    final tr = _tr(cs, i);
    if (i <= p) {
      trS += tr;
      pS += pdm;
      mS += mdm;
    } else {
      trS = trS - trS / p + tr;
      pS = pS - pS / p + pdm;
      mS = mS - mS / p + mdm;
    }
    if (i >= p && trS > 0) {
      final pdi = 100 * pS / trS;
      final mdi = 100 * mS / trS;
      dx[i] = (pdi + mdi) == 0 ? 0 : 100 * (pdi - mdi).abs() / (pdi + mdi);
    }
  }
  double a = 0;
  for (var i = p; i < 2 * p; i++) {
    a += dx[i];
  }
  a /= p;
  out[2 * p - 1] = a;
  for (var i = 2 * p; i < n; i++) {
    a = (a * (p - 1) + dx[i]) / p;
    out[i] = a;
  }
  return out;
}

class Ind {
  final List<double> e9, e21, e50, e200, rsi, atr, adx, hist, vavg;
  Ind(this.e9, this.e21, this.e50, this.e200, this.rsi, this.atr, this.adx,
      this.hist, this.vavg);
}

Ind computeInd(List<Candle> cs) {
  final closes = cs.map((e) => e.c).toList();
  final m12 = ema(closes, 12);
  final m26 = ema(closes, 26);
  final macd = List<double>.generate(closes.length, (i) => m12[i] - m26[i]);
  final sig = ema(macd, 9);
  final hist = List<double>.generate(closes.length, (i) => macd[i] - sig[i]);
  return Ind(
    ema(closes, 9),
    ema(closes, 21),
    ema(closes, 50),
    ema(closes, 200),
    rsiSeries(closes),
    atrSeries(cs),
    adxSeries(cs),
    hist,
    smaSeries(cs.map((e) => e.v).toList(), 20),
  );
}

// ================= Стратегия =================
const warmup = 210;

int dirAt(Ind d, List<Candle> cs, int i, bool loose) {
  if (i < warmup) return 0;
  final c = cs[i];
  if (d.adx[i] < (loose ? 15 : 20)) return 0;
  if (!loose && c.v < d.vavg[i] * 0.8) return 0;
  final look = loose ? 8 : 4;
  double minLow = c.l, maxHigh = c.h;
  for (var k = i - look; k < i; k++) {
    minLow = math.min(minLow, cs[k].l);
    maxHigh = math.max(maxHigh, cs[k].h);
  }
  final lo = loose ? 40.0 : 45.0;
  final hi = loose ? 70.0 : 68.0;
  final r = d.rsi[i];
  final up = d.e50[i] > d.e200[i] &&
      c.c > d.e21[i] &&
      c.c > c.o &&
      minLow <= d.e21[i] &&
      r > lo &&
      r < hi &&
      d.hist[i] > 0 &&
      (loose ||
          (c.c > d.e50[i] && r > d.rsi[i - 1] && d.hist[i] > d.hist[i - 1]));
  if (up) return 1;
  final down = d.e50[i] < d.e200[i] &&
      c.c < d.e21[i] &&
      c.c < c.o &&
      maxHigh >= d.e21[i] &&
      r < 100 - lo &&
      r > 100 - hi &&
      d.hist[i] < 0 &&
      (loose ||
          (c.c < d.e50[i] && r < d.rsi[i - 1] && d.hist[i] < d.hist[i - 1]));
  return down ? -1 : 0;
}

class Stats {
  int trades = 0, tp = 0, sl = 0, timeout = 0;
  double pf = 0, totalR = 0, maxDD = 0;
  double get hit => trades == 0 ? 0 : 100.0 * tp / trades;
}

const slAtr = 2.0; // стоп = 2 ATR (шире, чтобы комиссии меньше «съедали» прибыль)
const maxBars = 48;
const feeRate = 0.0011; // комиссии taker Bybit (2 x 0.055%)

Stats backtest(List<Candle> cs, Ind d, double rr, bool loose) {
  final s = Stats();
  double gw = 0, gl = 0, eq = 0, peak = 0;
  final n = cs.length;
  var i = warmup;
  while (i < n - 1) {
    final dir = dirAt(d, cs, i, loose);
    final risk = slAtr * d.atr[i];
    if (dir == 0 || risk <= 0) {
      i++;
      continue;
    }
    final entry = cs[i + 1].o;
    final sl = entry - dir * risk;
    final tp = entry + dir * risk * rr;
    double pnl = 0;
    var end = math.min(n - 1, i + maxBars);
    var kind = 0; // 1 tp, 2 sl, 3 timeout
    for (var j = i + 1; j <= end; j++) {
      final hitSL = dir == 1 ? cs[j].l <= sl : cs[j].h >= sl;
      final hitTP = dir == 1 ? cs[j].h >= tp : cs[j].l <= tp;
      if (hitSL) {
        pnl = -1;
        end = j;
        kind = 2;
        break;
      }
      if (hitTP) {
        pnl = rr;
        end = j;
        kind = 1;
        break;
      }
    }
    if (kind == 0) {
      kind = 3;
      pnl = dir * (cs[end].c - entry) / risk;
    }
    final r = pnl - feeRate * entry / risk;
    s.trades++;
    if (kind == 1) s.tp++;
    if (kind == 2) s.sl++;
    if (kind == 3) s.timeout++;
    if (r > 0) {
      gw += r;
    } else {
      gl += -r;
    }
    s.totalR += r;
    eq += r;
    peak = math.max(peak, eq);
    s.maxDD = math.max(s.maxDD, peak - eq);
    i = end + 1;
  }
  s.pf = gl == 0 ? (gw > 0 ? 99 : 0) : gw / gl;
  return s;
}

class Analysis {
  final int dir, trend; // trend: 1 вверх, -1 вниз, 0 боковик
  final double risk, adx;
  final Stats stats;
  Analysis(this.dir, this.trend, this.risk, this.adx, this.stats);
}

Analysis analyze(List<Candle> all, double rr, bool loose) {
  if (all.length < warmup + 50) return Analysis(0, 0, 0, 0, Stats());
  final cs = all.sublist(0, all.length - 1);
  final d = computeInd(cs);
  final stats = backtest(cs, d, rr, loose);
  final i = cs.length - 1;
  final dir = dirAt(d, cs, i, loose);
  final price = cs[i].c;
  int trend = 0;
  if (d.e50[i] > d.e200[i] && price > d.e50[i]) trend = 1;
  if (d.e50[i] < d.e200[i] && price < d.e50[i]) trend = -1;
  return Analysis(dir, trend, slAtr * d.atr[i], d.adx[i], stats);
}

// ================= UI =================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String symbol = symbols.first;
  String tf = '5';
  double rr = 1.5;
  bool loose = false;
  List<Candle> candles = [];
  WebSocketChannel? ch;
  StreamSubscription? sub;
  Timer? pingTimer;
  String status = 'Загрузка...';
  bool disposed = false;
  Analysis? cached;
  int cachedKey = 0;

  // масштаб и сдвиг графика
  double visibleF = 70;
  double offsetF = 0;
  double baseVisible = 70;
  double lastFocalX = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    sub?.cancel();
    pingTimer?.cancel();
    ch?.sink.close();
    setState(() {
      candles = [];
      offsetF = 0;
      status = 'Загрузка...';
    });
    final sym = symbol;
    final myTf = tf;
    try {
      var all = <Candle>[];
      int? end;
      for (var page = 0; page < 3; page++) {
        final url =
            'https://api.bybit.com/v5/market/kline?category=linear&symbol=$sym&interval=$myTf&limit=1000${end != null ? '&end=$end' : ''}';
        final r = await http.get(Uri.parse(url));
        final j = jsonDecode(r.body);
        if (r.statusCode != 200 || j['retCode'] != 0) {
          throw Exception('Bybit: HTTP ${r.statusCode} ${j['retMsg'] ?? ''}');
        }
        final list = (j['result']['list'] as List)
            .map((k) => Candle(int.parse(k[0]), double.parse(k[1]),
                double.parse(k[2]), double.parse(k[3]), double.parse(k[4]),
                double.parse(k[5])))
            .toList()
            .reversed
            .toList();
        if (sym != symbol || myTf != tf || disposed) return;
        if (list.isEmpty) break;
        all = [...list, ...all];
        end = list.first.t - 1;
        if (page == 0) {
          setState(() {
            candles = List.of(all);
            status = 'Онлайн';
          });
        }
        if (list.length < 1000) break;
      }
      if (sym != symbol || myTf != tf || disposed) return;
      setState(() => candles = all);
      connect(sym, myTf);
    } catch (e) {
      if (!disposed) {
        setState(() => status = 'Ошибка: $e');
        retry(sym, myTf);
      }
    }
  }

  void connect(String sym, String myTf) {
    ch = WebSocketChannel.connect(
        Uri.parse('wss://stream.bybit.com/v5/public/linear'));
    ch!.sink.add(jsonEncode({
      'op': 'subscribe',
      'args': ['kline.$myTf.$sym']
    }));
    pingTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      try {
        ch?.sink.add(jsonEncode({'op': 'ping'}));
      } catch (_) {}
    });
    sub = ch!.stream.listen((msg) {
      if (disposed || sym != symbol || myTf != tf) return;
      final m = jsonDecode(msg);
      final topic = m['topic'];
      if (topic == null || !(topic as String).startsWith('kline')) return;
      for (final k in (m['data'] as List)) {
        final c = Candle(k['start'], double.parse(k['open']),
            double.parse(k['high']), double.parse(k['low']),
            double.parse(k['close']), double.parse(k['volume']));
        setState(() {
          if (candles.isNotEmpty && candles.last.t == c.t) {
            candles[candles.length - 1] = c;
          } else if (candles.isNotEmpty && c.t > candles.last.t) {
            candles.add(c);
            if (offsetF > 0) offsetF += 1;
            if (candles.length > maxCandles) candles.removeAt(0);
          }
        });
      }
    }, onError: (_) => retry(sym, myTf), onDone: () => retry(sym, myTf));
  }

  void retry(String sym, String myTf) {
    if (disposed || sym != symbol || myTf != tf) return;
    setState(() => status = 'Переподключение...');
    Future.delayed(const Duration(seconds: 3), () {
      if (!disposed && sym == symbol && myTf == tf) start();
    });
  }

  @override
  void dispose() {
    disposed = true;
    sub?.cancel();
    pingTimer?.cancel();
    ch?.sink.close();
    super.dispose();
  }

  Analysis get an {
    if (candles.length < 2) return Analysis(0, 0, 0, 0, Stats());
    final key = Object.hash(candles.length, candles[candles.length - 2].t, rr,
        symbol, tf, loose);
    if (cached == null || key != cachedKey) {
      cached = analyze(candles, rr, loose);
      cachedKey = key;
    }
    return cached!;
  }

  String fmt(double p) => p.toStringAsFixed(p < 10 ? 4 : 2);

  Widget heading(String t) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 3),
        child: Text(t,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
      );

  Widget txt(String t, {Color? color, double size = 13}) =>
      Text(t, style: TextStyle(fontSize: size, color: color ?? Colors.white70, height: 1.3));

  Widget panel(Analysis a, double price) {
    final st = a.stats;
    final dir = a.dir;
    final spanDays = candles.length < 2
        ? 0.0
        : (candles.last.t - candles.first.t) / 86400000.0;
    final span = spanDays >= 2
        ? '${spanDays.toStringAsFixed(0)} дн.'
        : '${(spanDays * 24).toStringAsFixed(0)} ч.';

    final color = dir == 1 ? Colors.greenAccent : dir == -1 ? Colors.redAccent : Colors.white70;
    final title = dir == 1
        ? '🟢 ПОКУПАТЬ (LONG)'
        : dir == -1
            ? '🔴 ПРОДАВАТЬ (SHORT)'
            : '⚪ ПОКА НЕ ВХОДИТЬ';
    String sub;
    if (dir == 1) {
      sub = 'Сигнал на рост: система ждёт движения цены вверх.';
    } else if (dir == -1) {
      sub = 'Сигнал на падение: система ждёт движения цены вниз.';
    } else if (a.trend == 1) {
      sub = 'Рынок растёт, но удобного момента для входа нет. Ждём небольшой откат вниз и разворот вверх.';
    } else if (a.trend == -1) {
      sub = 'Рынок падает, но удобного момента для входа нет. Ждём небольшой отскок вверх и разворот вниз.';
    } else {
      sub = 'Рынок топчется на месте. Входить сейчас рискованно, лучше подождать.';
    }
    final trendText = a.trend == 1
        ? '📈 Тренд вверх (цена в целом растёт)'
        : a.trend == -1
            ? '📉 Тренд вниз (цена в целом падает)'
            : '➡️ Боковик (нет явного направления)';
    final strength = a.adx < 20
        ? 'Движение слабое, сигналы менее надёжны.'
        : a.adx < 30
            ? 'Движение умеренное.'
            : 'Движение сильное.';

    final risk = a.risk;
    final entry = price;
    final sl = entry - dir * risk;
    final tp = entry + dir * risk * rr;
    final slPct = entry == 0 ? 0 : risk / entry * 100;
    final tpPct = slPct * rr;

    final goodHist = st.trades >= 10 && st.pf >= 1.1;

    return Card(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          txt(sub),
          heading('Что сейчас на рынке'),
          txt(trendText),
          txt(strength),
          if (dir != 0) ...[
            heading('План сделки'),
            txt('Вход: ${fmt(entry)} (цена сейчас)'),
            txt('Стоп-лосс: ${fmt(sl)} — если цена дойдёт сюда, сделка закроется с небольшим убытком (около ${slPct.toStringAsFixed(2)}%).',
                color: Colors.redAccent.shade100),
            txt('Тейк-профит: ${fmt(tp)} — здесь фиксируем прибыль (около +${tpPct.toStringAsFixed(2)}%).',
                color: Colors.greenAccent.shade100),
            txt('Не рискуйте больше 1-2% депозита на одну сделку.', size: 12),
          ],
          heading('Как такие сигналы работали раньше'),
          if (st.trades < 10)
            txt('За последние $span таких сигналов было слишком мало (${st.trades}), чтобы оценить шансы. Попробуйте режим «Чаще» или таймфрейм 15 мин / 1 час.',
                color: Colors.orangeAccent)
          else ...[
            txt('За последние $span по ${symbol} было ${st.trades} сигналов. Цели достигли ${st.tp}, по стопу закрылись ${st.sl}, остальные ${st.timeout} закрылись по времени.'),
            const SizedBox(height: 3),
            Text('Шанс дойти до цели по истории: ${st.hit.toStringAsFixed(0)}%',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: goodHist ? Colors.greenAccent : Colors.orangeAccent)),
            const SizedBox(height: 3),
            txt(
                goodHist
                    ? 'В сумме с учётом комиссий стратегия была в плюсе (${st.totalR.toStringAsFixed(1)}R).'
                    : '⚠️ В сумме с учётом комиссий стратегия была в минусе (${st.totalR.toStringAsFixed(1)}R). Входить рискованно.',
                color: goodHist ? Colors.greenAccent.shade100 : Colors.orangeAccent),
            txt('Это статистика прошлого, а не обещание на будущее.', size: 11),
          ],
          heading('Настройки'),
          txt('Насколько далеко цель:', size: 12),
          Wrap(spacing: 6, children: [
            for (final e in {'Близко': 1.0, 'Средне': 1.5, 'Далеко': 2.0}.entries)
              ChoiceChip(
                label: Text(e.key),
                selected: rr == e.value,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => rr = e.value),
              ),
          ]),
          txt('Как часто сигналы:', size: 12),
          Wrap(spacing: 6, children: [
            ChoiceChip(
              label: const Text('Строго (реже, надёжнее)'),
              selected: !loose,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(() => loose = false),
            ),
            ChoiceChip(
              label: const Text('Чаще'),
              selected: loose,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(() => loose = true),
            ),
          ]),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Что значат слова', style: TextStyle(fontSize: 13)),
            children: [
              txt('LONG (покупка) — вы зарабатываете, если цена растёт.\n'
                  'SHORT (продажа) — вы зарабатываете, если цена падает.\n'
                  'Стоп-лосс — цена, где вы выходите, если угадали неправильно. Он ограничивает убыток.\n'
                  'Тейк-профит — цена, где вы забираете прибыль.\n'
                  'Цель «близко» достигается чаще, но прибыль с каждой сделки меньше. «Далеко» — наоборот.\n'
                  'Тренд — общее направление цены.\n'
                  '1R — размер вашего риска в одной сделке (расстояние до стопа).',
                  size: 12),
            ],
          ),
          const SizedBox(height: 6),
          txt('Это не финансовый совет. Никто не знает будущего точно. Фьючерсы с плечом могут привести к потере всего депозита.',
              color: Colors.white38, size: 10),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = an;
    final price = candles.isEmpty ? 0.0 : candles.last.c;
    final entry = price;
    final sl = entry - a.dir * a.risk;
    final tp = entry + a.dir * a.risk * rr;
    return Scaffold(
      appBar: AppBar(
        title: DropdownButton<String>(
          value: symbol,
          underline: const SizedBox(),
          items: symbols.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) {
            if (v == null) return;
            symbol = v;
            start();
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: Text(status, style: const TextStyle(fontSize: 12))),
          )
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(price == 0 ? '—' : fmt(price),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        ),
        Wrap(spacing: 6, children: [
          for (final e in tfs.entries)
            ChoiceChip(
              label: Text(e.key),
              selected: tf == e.value,
              visualDensity: VisualDensity.compact,
              onSelected: (_) {
                if (tf == e.value) return;
                tf = e.value;
                start();
              },
            ),
        ]),
        Expanded(
          flex: 5,
          child: candles.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(builder: (ctx, box) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (d) {
                      baseVisible = visibleF;
                      lastFocalX = d.focalPoint.dx;
                    },
                    onScaleUpdate: (d) {
                      setState(() {
                        if (d.scale != 1.0) {
                          visibleF = (baseVisible / d.scale).clamp(20.0, 300.0);
                        }
                        final w = box.maxWidth / visibleF;
                        offsetF += (d.focalPoint.dx - lastFocalX) / w;
                        lastFocalX = d.focalPoint.dx;
                        final maxOff = math.max(0.0, candles.length - visibleF);
                        offsetF = offsetF.clamp(0.0, maxOff);
                      });
                    },
                    onDoubleTap: () => setState(() {
                      offsetF = 0;
                      visibleF = 70;
                    }),
                    child: CustomPaint(
                      painter: ChartPainter(candles, visibleF.round(),
                          offsetF.round(), a.dir, entry, sl, tp),
                      size: Size.infinite,
                    ),
                  );
                }),
        ),
        Expanded(flex: 5, child: panel(a, price)),
      ]),
    );
  }
}

class ChartPainter extends CustomPainter {
  final List<Candle> all;
  final int visible, offset, dir;
  final double entry, sl, tp;
  ChartPainter(this.all, this.visible, this.offset, this.dir, this.entry,
      this.sl, this.tp);

  @override
  void paint(Canvas canvas, Size size) {
    final end = math.max(1, all.length - offset);
    final start = math.max(0, end - visible);
    final cs = all.sublist(start, end);
    if (cs.isEmpty) return;
    double hi = cs.map((e) => e.h).reduce(math.max);
    double lo = cs.map((e) => e.l).reduce(math.min);
    final showLevels = dir != 0 && offset == 0;
    if (showLevels) {
      for (final v in [sl, tp]) {
        hi = math.max(hi, v);
        lo = math.min(lo, v);
      }
    }
    final pad = (hi - lo) * 0.05 + 1e-9;
    hi += pad;
    lo -= pad;
    double y(double p) => size.height * (1 - (p - lo) / (hi - lo));
    final w = size.width / math.max(visible, cs.length);

    void label(String t, double yy, Color col) {
      final tp = TextPainter(
          text: TextSpan(text: t, style: TextStyle(fontSize: 10, color: col)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(size.width - tp.width - 2, yy - tp.height));
    }

    for (var g = 0; g <= 4; g++) {
      final p = lo + (hi - lo) * g / 4;
      canvas.drawLine(Offset(0, y(p)), Offset(size.width, y(p)),
          Paint()..color = Colors.white10);
      label(p.toStringAsFixed(p < 10 ? 4 : 1), y(p), Colors.white38);
    }

    final closes = all.map((e) => e.c).toList();
    final e21 = ema(closes, 21);
    final e50 = ema(closes, 50);

    for (var i = 0; i < cs.length; i++) {
      final c = cs[i];
      final x = i * w + w / 2;
      final up = c.c >= c.o;
      final p = Paint()
        ..color = up ? Colors.greenAccent.shade700 : Colors.redAccent
        ..strokeWidth = 1;
      canvas.drawLine(Offset(x, y(c.h)), Offset(x, y(c.l)), p);
      final top = y(up ? c.c : c.o);
      final bot = y(up ? c.o : c.c);
      canvas.drawRect(
          Rect.fromLTRB(x - w * 0.35, top, x + w * 0.35, bot < top + 1 ? top + 1 : bot),
          p..style = PaintingStyle.fill);
    }

    void line(List<double> v, Color col) {
      final path = Path();
      for (var i = 0; i < cs.length; i++) {
        final pt = Offset(i * w + w / 2, y(v[start + i]));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    }

    line(e21, Colors.amber);
    line(e50, Colors.lightBlueAccent);

    void hline(double v, Color col, String t) {
      final p = Paint()
        ..color = col
        ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y(v)), Offset(x + 5, y(v)), p);
      }
      label(t, y(v), col);
    }

    if (showLevels) {
      hline(entry, Colors.white70, 'Вход');
      hline(sl, Colors.red, 'Стоп');
      hline(tp, Colors.green, 'Цель');
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter old) => true;
}
