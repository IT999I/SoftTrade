import 'package:SoftTrade/smc_indicators/widgets/smc_control_panel.dart';
import 'package:SoftTrade/smc_indicators/services/smc_detector_service.dart';
import 'package:SoftTrade/smc_indicators/models/smc_element_model.dart';
import 'package:SoftTrade/smc_indicators/widgets/smc_chart_overlay.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

const appVersion = 'v3';

void main() => runApp(const App());

// ================= Цвета =================
const bgC = Color(0xFF0B0E14);
const cardC = Color(0xFF151A23);
const cardC2 = Color(0xFF1C2230);
const upC = Color(0xFF2EBD85);
const downC = Color(0xFFF6465D);
const goldC = Color(0xFFF0B90B);
const mutedC = Color(0xFF8A94A6);

// ================= Монеты =================
const coins = <List<String>>[
  ['BTCUSDT', 'Bitcoin'],
  ['ETHUSDT', 'Ethereum'],
  ['XRPUSDT', 'XRP'],
  ['BNBUSDT', 'BNB'],
  ['SOLUSDT', 'Solana'],
  ['DOGEUSDT', 'Dogecoin'],
  ['ADAUSDT', 'Cardano'],
  ['TRXUSDT', 'TRON'],
  ['LINKUSDT', 'Chainlink'],
  ['AVAXUSDT', 'Avalanche'],
  ['TONUSDT', 'Toncoin'],
  ['1000SHIBUSDT', 'Shiba Inu'],
  ['DOTUSDT', 'Polkadot'],
  ['LTCUSDT', 'Litecoin'],
  ['BCHUSDT', 'Bitcoin Cash'],
  ['XLMUSDT', 'Stellar'],
  ['SUIUSDT', 'Sui'],
  ['HBARUSDT', 'Hedera'],
  ['UNIUSDT', 'Uniswap'],
  ['NEARUSDT', 'NEAR Protocol'],
  ['APTUSDT', 'Aptos'],
  ['ICPUSDT', 'Internet Computer'],
  ['ETCUSDT', 'Ethereum Classic'],
  ['FILUSDT', 'Filecoin'],
  ['ATOMUSDT', 'Cosmos'],
  ['ARBUSDT', 'Arbitrum'],
  ['OPUSDT', 'Optimism'],
  ['INJUSDT', 'Injective'],
  ['AAVEUSDT', 'Aave'],
  ['TAOUSDT', 'Bittensor'],
];

const about = <String, String>{
  'BTC': 'Первая и самая известная криптовалюта, создана в 2009 году. Часто называют «цифровым золотом». Всего будет выпущено не больше 21 млн монет.',
  'ETH': 'Платформа смарт-контрактов: на ней работают DeFi, NFT и тысячи приложений. С 2022 года использует Proof-of-Stake.',
  'XRP': 'Токен сети XRP Ledger, рассчитан на быстрые и дешёвые международные переводы. Связан с компанией Ripple.',
  'BNB': 'Токен экосистемы Binance и сети BNB Chain: оплата комиссий и участие в приложениях сети.',
  'SOL': 'Быстрый блокчейн Solana с низкими комиссиями. Популярен для DeFi, NFT и мемкоинов.',
  'DOGE': 'Мемкоин, созданный в 2013 году как шутка. Известен благодаря сообществу и упоминаниям в соцсетях.',
  'ADA': 'Токен блокчейна Cardano. Разработка опирается на научный подход и формальную проверку кода.',
  'TRX': 'Токен сети TRON. Много переводов стейблкоина USDT проходит именно по этой сети.',
  'LINK': 'Chainlink — сеть «оракулов», которая передаёт данные из внешнего мира в смарт-контракты.',
  'AVAX': 'Avalanche — быстрая платформа смарт-контрактов, на которой можно создавать собственные сети.',
  'TON': 'Блокчейн, который изначально разрабатывала команда Telegram. Сейчас развивается сообществом.',
  'SHIB': 'Мемкоин, вдохновлённый Dogecoin. На Bybit торгуется как 1000SHIB: одна единица равна 1000 SHIB.',
  'DOT': 'Polkadot — сеть, которая объединяет разные блокчейны (парачейны).',
  'LTC': 'Litecoin — одна из старейших криптовалют (2011). Быстрее и дешевле Bitcoin для переводов.',
  'BCH': 'Bitcoin Cash — ответвление Bitcoin (2017) с увеличенным размером блока.',
  'XLM': 'Stellar — сеть для быстрых и дешёвых платежей и переводов между валютами.',
  'SUI': 'Sui — молодой блокчейн (2023) с высокой скоростью, использует язык смарт-контрактов Move.',
  'HBAR': 'Hedera — распределённый реестр на технологии hashgraph, управляется советом крупных компаний.',
  'UNI': 'Uniswap — крупнейшая децентрализованная биржа на Ethereum. UNI — токен голосования.',
  'NEAR': 'NEAR Protocol — быстрая платформа с упором на простоту для разработчиков и пользователей.',
  'APT': 'Aptos — блокчейн на языке Move, создан бывшими разработчиками из Meta.',
  'ICP': 'Internet Computer — сеть, где приложения работают прямо в блокчейне, без обычных серверов.',
  'ETC': 'Ethereum Classic — исходная цепочка Ethereum, сохранившаяся после раскола в 2016 году.',
  'FIL': 'Filecoin — децентрализованное хранилище данных.',
  'ATOM': 'Cosmos — «интернет блокчейнов», сеть, связывающая независимые блокчейны.',
  'ARB': 'Arbitrum — решение второго уровня для Ethereum, которое снижает комиссии.',
  'OP': 'Optimism — решение второго уровня для Ethereum с низкими комиссиями.',
  'INJ': 'Injective — блокчейн для децентрализованных финансов и торговли.',
  'AAVE': 'Aave — крупный протокол децентрализованного кредитования.',
  'TAO': 'Bittensor — децентрализованная сеть, где участники обмениваются результатами машинного обучения.',
};

String shortName(String sym) => sym.replaceAll('USDT', '').replaceAll('1000', '');

const tfs = {'1м': '1', '5м': '5', '15м': '15', '1ч': '60'};
const maxCandles = 3000;
const horizonBars = 12;

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Crypto Signals & SMC',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: bgC,
          colorScheme: const ColorScheme.dark(primary: goldC, surface: cardC),
          appBarTheme: const AppBarTheme(backgroundColor: bgC, elevation: 0),
        ),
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

// ================= Сигнал на вход =================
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

const slAtr = 2.0;
const maxBars = 48;
const feeRate = 0.0011;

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
    var kind = 0;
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

// ================= Прогноз направления =================
int biasAt(Ind d, List<Candle> cs, int i) {
  var s = 0;
  s += d.e9[i] > d.e21[i] ? 1 : -1;
  s += d.e21[i] > d.e50[i] ? 1 : -1;
  s += d.e50[i] > d.e200[i] ? 1 : -1;
  s += cs[i].c > d.e21[i] ? 1 : -1;
  s += d.rsi[i] > 50 ? 1 : -1;
  s += d.hist[i] > 0 ? 1 : -1;
  return s;
}

class Forecast {
  int bias = 0, n = 0;
  double probUp = 50, baseUp = 50;
  int get dir => bias >= 2 ? 1 : (bias <= -2 ? -1 : 0);
}

Forecast makeForecast(List<Candle> cs, Ind d) {
  final f = Forecast();
  final i = cs.length - 1;
  f.bias = biasAt(d, cs, i);
  var ups = 0, n = 0, allUp = 0, allN = 0;
  for (var k = warmup; k < cs.length - horizonBars; k++) {
    final b = biasAt(d, cs, k);
    final up = cs[k + horizonBars].c > cs[k].c;
    allN++;
    if (up) allUp++;
    final match = f.bias >= 2 ? b >= f.bias : (f.bias <= -2 ? b <= f.bias : b == f.bias);
    if (match) {
      n++;
      if (up) ups++;
    }
  }
  f.n = n;
  f.probUp = n == 0 ? 50 : 100.0 * ups / n;
  f.baseUp = allN == 0 ? 50 : 100.0 * allUp / allN;
  return f;
}

class Analysis {
  final int dir, trend;
  final double risk, adx, rsi;
  final Stats stats;
  final Forecast fc;
  Analysis(this.dir, this.trend, this.risk, this.adx, this.rsi, this.stats, this.fc);
}

Analysis emptyAnalysis() => Analysis(0, 0, 0, 0, 50, Stats(), Forecast());

Analysis analyze(List<Candle> all, double rr, bool loose) {
  if (all.length < warmup + 50) return emptyAnalysis();
  final cs = all.sublist(0, all.length - 1);
  final d = computeInd(cs);
  final stats = backtest(cs, d, rr, loose);
  final i = cs.length - 1;
  final dir = dirAt(d, cs, i, loose);
  final price = cs[i].c;
  var trend = 0;
  if (d.e50[i] > d.e200[i] && price > d.e50[i]) trend = 1;
  if (d.e50[i] < d.e200[i] && price < d.e50[i]) trend = -1;
  return Analysis(dir, trend, slAtr * d.atr[i], d.adx[i], d.rsi[i], stats,
      makeForecast(cs, d));
}

String hzText(String tf) {
  final m = int.parse(tf) * horizonBars;
  return m < 60 ? '$m мин' : '${m ~/ 60} ч';
}

String fmtPrice(double p) {
  if (p >= 1000) return p.toStringAsFixed(1);
  if (p >= 10) return p.toStringAsFixed(2);
  if (p >= 1) return p.toStringAsFixed(3);
  return p.toStringAsFixed(5);
}

String fmtBig(double v) {
  if (v >= 1e9) return '${(v / 1e9).toStringAsFixed(2)} млрд USDT';
  if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(2)} млн USDT';
  return '${v.toStringAsFixed(0)} USDT';
}

Future<Map<String, dynamic>?> fetchTicker(String sym) async {
  final r = await http.get(Uri.parse(
      'https://api.bybit.com/v5/market/tickers?category=linear&symbol=$sym'));
  final j = jsonDecode(r.body);
  if (j['retCode'] != 0) return null;
  final l = j['result']['list'] as List;
  return l.isEmpty ? null : Map<String, dynamic>.from(l.first);
}

// ================= Главная страница =================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String symbol = 'BTCUSDT';
  String tf = '5';
  double rr = 1.5;
  bool loose = false;
  List<Candle> candles = [];
  WebSocketChannel? ch;
  StreamSubscription? sub;
  Timer? pingTimer;
  String status = 'Загрузка...';
  bool online = false;
  bool disposed = false;
  Analysis? cached;
  int cachedKey = 0;

  // Настройки SMC фильтров
  Map<SMCType, bool> _currentFilters = {
    SMCType.orderBlock: true,
    SMCType.breakerBlock: true,
    SMCType.mitigationBlock: true,
    SMCType.wick: true,
  };
  TMType _currentTf = TMType.h4;
  final StopLossMode _slMode = StopLossMode.conservative;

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
      online = false;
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
          throw Exception('Bybit: ${j['retMsg'] ?? r.statusCode}');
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
            online = true;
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
        setState(() {
          online = false;
          status = 'Ошибка связи';
        });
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
            if (candles.length > maxCandles) candles.removeAt(0);
          }
        });
      }
    }, onError: (_) => retry(sym, myTf), onDone: () => retry(sym, myTf));
  }

  void retry(String sym, String myTf) {
    if (disposed || sym != symbol || myTf != tf) return;
    setState(() {
      online = false;
      status = 'Переподключение...';
    });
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
    if (candles.length < 2) return emptyAnalysis();
    final key = Object.hash(candles.length, candles[candles.length - 2].t, rr,
        symbol, tf, loose);
    if (cached == null || key != cachedKey) {
      cached = analyze(candles, rr, loose);
      cachedKey = key;
    }
    return cached!;
  }

  @override
  Widget build(BuildContext context) {
    // Преобразуем свечи для детектора SMC
    List<Map<String, dynamic>> rawCandles = candles.map((c) => {
      'open': c.o,
      'high': c.h,
      'low': c.l,
      'close': c.c,
      'volume': c.v,
    }).toList();

    // Детектируем SMC элементы (Ордер блоки, брейкеры, митигейшн, тени)
    List<SMCElement> allElements = [
      ...SMCDetectorService.detectOrderBlocks(rawCandles, _currentTf, _slMode),
      ...SMCDetectorService.detectBreakerBlocks(rawCandles, _currentTf, _slMode),
      ...SMCDetectorService.detectMitigationBlocks(rawCandles, _currentTf, _slMode),
      ...SMCDetectorService.detectWicks(rawCandles, _currentTf, _slMode),
    ];

    double minP = candles.isEmpty ? 90.0 : candles.map((e) => e.l).reduce(math.min);
    double maxP = candles.isEmpty ? 130.0 : candles.map((e) => e.h).reduce(math.max);

    return Scaffold(
      appBar: AppBar(
        title: Text('SoftTrade - Анализ ($symbol)'),
      ),
      body: Column(
        children: [
          // 1. Панель управления ордер-блоками и таймфреймами (согласно ТЗ)
          SMCControlPanel(
            onFiltersChanged: (filters, selectedTf) {
              setState(() {
                _currentFilters = filters;
                _currentTf = selectedTf;
              });
            },
          ),
          
          // 2. Основная область с графиком и наложением зон SMC
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    // Заглушка под график (или твой виджет отрисовки свечей)
                    Container(
                      color: Colors.black,
                      child: Center(
                        child: Text(
                          'Загружено свечей: ${candles.length}\nСтатус: $status',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: mutedC),
                        ),
                      ),
                    ),

                    // Оверлей для красивой отрисовки зон ордер-блоков без наложения друг на друга
                    SMCChartOverlay(
                      elements: allElements,
                      activeFilters: _currentFilters,
                      chartWidth: constraints.maxWidth,
                      chartHeight: constraints.maxHeight,
                      minPrice: minP == maxP ? minP - 1 : minP,
                      maxPrice: minP == maxP ? maxP + 1 : maxP,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
