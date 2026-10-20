import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

void main() => runApp(const App());

const symbols = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'XRPUSDT', 'BNBUSDT', 'DOGEUSDT'];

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
// Вход по тренду после отката к EMA21 при подтверждении ADX, RSI, MACD и объёмом.
// Старший тренд: EMA50 против EMA200.
const warmup = 210;

int dirAt(Ind d, List<Candle> cs, int i) {
  if (i < warmup) return 0;
  final c = cs[i];
  final volOk = c.v >= d.vavg[i] * 0.8;
  if (!volOk || d.adx[i] < 20) return 0;
  double minLow = c.l, maxHigh = c.h;
  for (var k = i - 4; k < i; k++) {
    minLow = math.min(minLow, cs[k].l);
    maxHigh = math.max(maxHigh, cs[k].h);
  }
  final up = d.e50[i] > d.e200[i] &&
      c.c > d.e50[i] &&
      c.c > d.e21[i] &&
      c.c > c.o &&
      minLow <= d.e21[i] &&
      d.rsi[i] > 45 &&
      d.rsi[i] < 68 &&
      d.rsi[i] > d.rsi[i - 1] &&
      d.hist[i] > 0 &&
      d.hist[i] > d.hist[i - 1];
  if (up) return 1;
  final down = d.e50[i] < d.e200[i] &&
      c.c < d.e50[i] &&
      c.c < d.e21[i] &&
      c.c < c.o &&
      maxHigh >= d.e21[i] &&
      d.rsi[i] < 55 &&
      d.rsi[i] > 32 &&
      d.rsi[i] < d.rsi[i - 1] &&
      d.hist[i] < 0 &&
      d.hist[i] < d.hist[i - 1];
  return down ? -1 : 0;
}

class Stats {
  int trades = 0, wins = 0;
  double winrate = 0, pf = 0, totalR = 0, maxDD = 0;
}

const slAtr = 1.5; // стоп = 1.5 ATR
const maxBars = 48; // выход по времени (4 часа)
const feeRate = 0.0012; // комиссии + проскальзывание за круг

Stats backtest(List<Candle> cs, Ind d, double rr) {
  final s = Stats();
  double gw = 0, gl = 0, eq = 0, peak = 0;
  final n = cs.length;
  var i = warmup;
  while (i < n - 1) {
    final dir = dirAt(d, cs, i);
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
    var done = false;
    for (var j = i + 1; j <= end; j++) {
      final hitSL = dir == 1 ? cs[j].l <= sl : cs[j].h >= sl;
      final hitTP = dir == 1 ? cs[j].h >= tp : cs[j].l <= tp;
      if (hitSL) {
        pnl = -1; // при одновременном касании считаем худший случай
        end = j;
        done = true;
        break;
      }
      if (hitTP) {
        pnl = rr;
        end = j;
        done = true;
        break;
      }
    }
    if (!done) pnl = dir * (cs[end].c - entry) / risk;
    final r = pnl - feeRate * entry / risk;
    s.trades++;
    if (r > 0) {
      s.wins++;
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
  s.winrate = s.trades == 0 ? 0 : 100 * s.wins / s.trades;
  s.pf = gl == 0 ? (gw > 0 ? 99 : 0) : gw / gl;
  return s;
}

class Analysis {
  final int dir;
  final double entry, sl, tp;
  final Stats stats;
  Analysis(this.dir, this.entry, this.sl, this.tp, this.stats);
}

Analysis analyze(List<Candle> all, double rr) {
  if (all.length < warmup + 50) {
    return Analysis(0, 0, 0, 0, Stats());
  }
  final cs = all.sublist(0, all.length - 1); // только закрытые свечи
  final d = computeInd(cs);
  final stats = backtest(cs, d, rr);
  final i = cs.length - 1;
  final dir = dirAt(d, cs, i);
  final price = all.last.c;
  final risk = slAtr * d.atr[i];
  return Analysis(dir, price, price - dir * risk, price + dir * risk * rr, stats);
}

// ================= UI =================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String symbol = symbols.first;
  double rr = 1.5;
  List<Candle> candles = [];
  WebSocketChannel? ch;
  StreamSubscription? sub;
  Timer? pingTimer;
  String status = 'Загрузка...';
  bool disposed = false;
  Analysis? cached;
  int cachedKey = 0;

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
      status = 'Загрузка...';
    });
    final sym = symbol;
    try {
      final r = await http.get(Uri.parse(
          'https://api.bybit.com/v5/market/kline?category=linear&symbol=$sym&interval=5&limit=1000'));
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
          .toList(); // Bybit отдаёт от новых к старым
      if (sym != symbol || disposed) return;
      setState(() {
        candles = list;
        status = 'Онлайн';
      });
      connect(sym);
    } catch (e) {
      if (!disposed) {
        setState(() => status = 'Ошибка: $e');
        retry(sym);
      }
    }
  }

  void connect(String sym) {
    ch = WebSocketChannel.connect(
        Uri.parse('wss://stream.bybit.com/v5/public/linear'));
    ch!.sink.add(jsonEncode({
      'op': 'subscribe',
      'args': ['kline.5.$sym']
    }));
    pingTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      try {
        ch?.sink.add(jsonEncode({'op': 'ping'}));
      } catch (_) {}
    });
    sub = ch!.stream.listen((msg) {
      if (disposed) return;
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
            if (candles.length > 1000) candles.removeAt(0);
          }
        });
      }
    }, onError: (_) => retry(sym), onDone: () => retry(sym));
  }

  void retry(String sym) {
    if (disposed || sym != symbol) return;
    setState(() => status = 'Переподключение...');
    Future.delayed(const Duration(seconds: 3), () {
      if (!disposed && sym == symbol) start();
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
    final key = candles.isEmpty
        ? 0
        : Object.hash(candles.length, candles[candles.length - 2 < 0 ? 0 : candles.length - 2].t, rr, symbol);
    if (cached == null || key != cachedKey) {
      cached = analyze(candles, rr);
      cachedKey = key;
    } else if (candles.isNotEmpty && cached!.dir != 0) {
      // цена входа следует за текущей ценой
    }
    return cached!;
  }

  @override
  Widget build(BuildContext context) {
    final a = an;
    final st = a.stats;
    final price = candles.isEmpty ? 0.0 : candles.last.c;
    final color = a.dir == 1 ? Colors.green : a.dir == -1 ? Colors.red : Colors.grey;
    final label = a.dir == 1 ? 'LONG' : a.dir == -1 ? 'SHORT' : 'ЖДАТЬ';
    final good = st.trades >= 30 && st.winrate >= 60 && st.pf > 1.1;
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
          padding: const EdgeInsets.all(6),
          child: Text(price.toStringAsFixed(price < 10 ? 4 : 2),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: candles.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : CustomPaint(painter: ChartPainter(candles, a), size: Size.infinite),
        ),
        Card(
          margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(label,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                const Spacer(),
                for (final v in [1.0, 1.5, 2.0])
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: ChoiceChip(
                      label: Text('R:R $v'),
                      selected: rr == v,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => rr = v),
                    ),
                  ),
              ]),
              if (a.dir != 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Вход ${a.entry.toStringAsFixed(2)} | SL ${a.sl.toStringAsFixed(2)} | TP ${a.tp.toStringAsFixed(2)}'),
                ),
              const Divider(),
              Text('Бэктест на истории (~3.5 дня, учтены комиссии):',
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
              Text(
                  'Сделок ${st.trades} | Винрейт ${st.winrate.toStringAsFixed(0)}% | '
                  'Profit factor ${st.pf.toStringAsFixed(2)} | Итого ${st.totalR.toStringAsFixed(1)}R | '
                  'Макс. просадка ${st.maxDD.toStringAsFixed(1)}R',
                  style: TextStyle(fontSize: 13, color: good ? Colors.greenAccent : Colors.orangeAccent)),
              if (st.trades < 30)
                const Text('Мало сделок: статистика ненадёжна.',
                    style: TextStyle(fontSize: 11, color: Colors.orangeAccent)),
              const SizedBox(height: 4),
              const Text(
                  'Не финансовый совет. Прошлые результаты не гарантируют будущих. Фьючерсы с плечом могут привести к потере депозита.',
                  style: TextStyle(fontSize: 10, color: Colors.white38)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class ChartPainter extends CustomPainter {
  final List<Candle> all;
  final Analysis a;
  ChartPainter(this.all, this.a);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 70;
    final cs = all.length > n ? all.sublist(all.length - n) : all;
    double hi = cs.map((e) => e.h).reduce(math.max);
    double lo = cs.map((e) => e.l).reduce(math.min);
    if (a.dir != 0) {
      for (final v in [a.sl, a.tp]) {
        hi = math.max(hi, v);
        lo = math.min(lo, v);
      }
    }
    final pad = (hi - lo) * 0.05 + 1e-9;
    hi += pad;
    lo -= pad;
    double y(double p) => size.height * (1 - (p - lo) / (hi - lo));
    final w = size.width / cs.length;

    final closes = all.map((e) => e.c).toList();
    final e21 = ema(closes, 21);
    final e50 = ema(closes, 50);
    final off = all.length - cs.length;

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
        final pt = Offset(i * w + w / 2, y(v[off + i]));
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

    void hline(double v, Color col) {
      final p = Paint()
        ..color = col
        ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y(v)), Offset(x + 5, y(v)), p);
      }
    }

    if (a.dir != 0) {
      hline(a.entry, Colors.white54);
      hline(a.sl, Colors.red);
      hline(a.tp, Colors.green);
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter old) => true;
}
