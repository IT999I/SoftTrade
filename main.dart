import 'package:SoftTrade/smc_indicators/widgets/smc_control_panel.dart';
import 'package:SoftTrade/smc_indicators/services/smc_detector_service.dart';
import 'package:SoftTrade/smc_indicators/models/smc_element_model.dart';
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
        title: 'Crypto Signals',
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
// Перевес индикаторов от -6 (всё вниз) до +6 (всё вверх).
// Вероятность считается честно: как часто цена росла через horizonBars свечей
// после такой же картины в истории этой монеты.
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

Future<Map<String, Map<String, dynamic>>> fetchAllTickers() async {
  final r = await http.get(
      Uri.parse('https://api.bybit.com/v5/market/tickers?category=linear'));
  final j = jsonDecode(r.body);
  final out = <String, Map<String, dynamic>>{};
  for (final e in (j['result']['list'] as List)) {
    out[e['symbol']] = Map<String, dynamic>.from(e);
  }
  return out;
}

// ================= Экран =================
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
            if (offsetF > 0) offsetF += 1;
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

  // ---------- окна ----------
  void pickCoin() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardC,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => CoinPicker(
        current: symbol,
        onPick: (s) {
          Navigator.pop(ctx);
          if (s != symbol) {
            symbol = s;
            start();
          }
        },
        onInfo: (s) => showCoinInfo(s),
      ),
    );
  }

  void showCoinInfo(String sym) {
    final name = shortName(sym);
    final full = coins.firstWhere((e) => e[0] == sym, orElse: () => [sym, name])[1];
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: cardC,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CoinAvatar(name: name, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(full, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('$name / USDT, бессрочный фьючерс', style: const TextStyle(color: mutedC, fontSize: 12)),
                  ]),
                ),
                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
              ]),
              const SizedBox(height: 12),
              Text(about[name] ?? 'Описание для этой монеты пока не добавлено.',
                  style: const TextStyle(height: 1.4, color: Colors.white70)),
              const SizedBox(height: 14),
              FutureBuilder<Map<String, dynamic>?>(
                future: fetchTicker(sym),
                builder: (c, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
                  }
                  final t = snap.data;
                  if (t == null) {
                    return const Text('Не удалось загрузить данные с Bybit.', style: TextStyle(color: mutedC));
                  }
                  double n(String k) => double.tryParse('${t[k]}') ?? 0;
                  final chg = n('price24hPcnt') * 100;
                  final fr = n('fundingRate') * 100;
                  Widget row(String a, String b, {Color? col}) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(a, style: const TextStyle(color: mutedC)),
                          Text(b, style: TextStyle(fontWeight: FontWeight.w600, color: col)),
                        ]),
                      );
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: cardC2, borderRadius: BorderRadius.circular(16)),
                    child: Column(children: [
                      row('Цена сейчас', fmtPrice(n('lastPrice'))),
                      row('Изменение за 24 ч', '${chg >= 0 ? '+' : ''}${chg.toStringAsFixed(2)}%',
                          col: chg >= 0 ? upC : downC),
                      row('Максимум за 24 ч', fmtPrice(n('highPrice24h'))),
                      row('Минимум за 24 ч', fmtPrice(n('lowPrice24h'))),
                      row('Объём торгов за 24 ч', fmtBig(n('turnover24h'))),
                      row('Открытые позиции', fmtBig(n('openInterestValue'))),
                      row('Ставка финансирования', '${fr.toStringAsFixed(4)}%'),
                    ]),
                  );
                },
              ),
              const SizedBox(height: 10),
              const Text(
                  'Ставка финансирования: плата между покупателями и продавцами каждые 8 часов. Если она положительная, покупатели платят продавцам. Открытые позиции показывают, сколько денег сейчас «в игре».',
                  style: TextStyle(color: mutedC, fontSize: 11, height: 1.4)),
              const SizedBox(height: 6),
              const Text('Общая справка, не рекомендация к покупке.',
                  style: TextStyle(color: mutedC, fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }

  void showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardC,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        Widget chip(String t, bool sel, VoidCallback f) => ChoiceChip(
              label: Text(t),
              selected: sel,
              selectedColor: goldC.withOpacity(0.25),
              onSelected: (_) {
                f();
                setSheet(() {});
                setState(() {});
              },
            );
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Настройки сигнала', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            const Text('Насколько далеко ставить цель по прибыли', style: TextStyle(color: mutedC)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              chip('Близко (чаще, но меньше)', rr == 1.0, () => rr = 1.0),
              chip('Средне', rr == 1.5, () => rr = 1.5),
              chip('Далеко (реже, но больше)', rr == 2.0, () => rr = 2.0),
            ]),
            const SizedBox(height: 14),
            const Text('Как часто показывать сигналы на вход', style: TextStyle(color: mutedC)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              chip('Строго (реже, надёжнее)', !loose, () => loose = false),
              chip('Чаще', loose, () => loose = true),
            ]),
            const SizedBox(height: 10),
          ]),
        );
      }),
    );
  }

  void showHelp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardC,
        title: const Text('Что значат слова'),
        content: const SingleChildScrollView(
          child: Text(
              'Вверх / LONG (покупка) — вы зарабатываете, если цена растёт.\n\n'
              'Вниз / SHORT (продажа) — вы зарабатываете, если цена падает.\n\n'
              'Стоп — цена, на которой вы выходите, если ошиблись. Он ограничивает убыток.\n\n'
              'Цель — цена, на которой вы забираете прибыль.\n\n'
              'Тренд — общее направление цены за последнее время.\n\n'
              'Таймфрейм (1м, 5м, 15м, 1ч) — сколько времени «живёт» одна свеча.\n\n'
              'Жёлтая линия — средняя цена за последние 21 свечу, голубая — за 50. Если цена выше линий, чаще идёт рост.\n\n'
              'График: проведите пальцем — листаете историю, двумя пальцами — масштаб, двойной тап — вернуться к текущей цене.',
              style: TextStyle(height: 1.35)),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно'))],
      ),
    );
  }

  // ---------- карточки ----------
  Widget cardBox(Widget child, {Color? color}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color ?? cardC, borderRadius: BorderRadius.circular(20)),
        child: child,
      );

  Widget small(String t, {Color? c, double s = 12.5}) =>
      Text(t, style: TextStyle(fontSize: s, color: c ?? mutedC, height: 1.35));

  Widget forecastCard(Analysis a) {
    final f = a.fc;
    final hz = hzText(tf);
    final dir = f.dir;
    final col = dir == 1 ? upC : dir == -1 ? downC : mutedC;
    final word = dir == 1 ? 'ВВЕРХ' : dir == -1 ? 'ВНИЗ' : 'НЕЯСНО';
    final probShown = dir == -1 ? 100 - f.probUp : f.probUp;
    final upP = f.probUp.clamp(1.0, 99.0);
    final base = f.baseUp;
    final edge = (f.probUp - base).abs();
    String reliab;
    if (f.n < 30) {
      reliab = 'Похожих случаев в истории мало — оценка ненадёжна.';
    } else if (dir == 0) {
      reliab = 'Индикаторы показывают разные стороны — явного перевеса нет.';
    } else if (edge < 3) {
      reliab = 'Перевес слабый: это почти как подбрасывание монетки. Не стоит полагаться на прогноз.';
    } else if (edge < 7) {
      reliab = 'Небольшой перевес в эту сторону. Прогноз можно учитывать, но он не точный.';
    } else {
      reliab = 'Заметный перевес в эту сторону, но гарантий нет.';
    }
    return cardBox(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: col.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(dir == 1 ? Icons.trending_up : dir == -1 ? Icons.trending_down : Icons.trending_flat,
                color: col, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              small('Прогноз на ближайшие $hz'),
              Text(word, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: col)),
            ]),
          ),
          if (f.n > 0 && dir != 0)
            Text('${probShown.toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: col)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(children: [
              Expanded(flex: upP.round(), child: Container(color: upC)),
              Expanded(flex: (100 - upP).round(), child: Container(color: downC)),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Вверх ${f.probUp.toStringAsFixed(0)}%', style: const TextStyle(color: upC, fontSize: 12, fontWeight: FontWeight.w600)),
          Text('Вниз ${(100 - f.probUp).toStringAsFixed(0)}%', style: const TextStyle(color: downC, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        small(f.n == 0
            ? 'Недостаточно данных.'
            : 'Как считается: в истории этой монеты было ${f.n} похожих моментов. После них цена через $hz оказывалась выше в ${f.probUp.toStringAsFixed(0)}% случаев (в среднем по всем моментам — в ${base.toStringAsFixed(0)}%).'),
        const SizedBox(height: 4),
        small(reliab, c: Colors.white70),
      ]),
    );
  }

  Widget levelTile(String title, String value, String sub, Color col) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(color: cardC2, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(title, style: TextStyle(fontSize: 11, color: col, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            FittedBox(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 10, color: mutedC)),
          ]),
        ),
      );

  Widget signalCard(Analysis a, double price) {
    final planDir = a.dir != 0 ? a.dir : a.fc.dir;
    final hasSignal = a.dir != 0;
    final pillCol = a.dir == 1 ? upC : a.dir == -1 ? downC : mutedC;
    final pill = a.dir == 1 ? 'LONG — покупка' : a.dir == -1 ? 'SHORT — продажа' : 'Пока нет';
    String sub;
    if (hasSignal) {
      sub = a.dir == 1
          ? 'Сработали все условия на покупку: тренд вверх, был откат и цена развернулась вверх.'
          : 'Сработали все условия на продажу: тренд вниз, был отскок и цена развернулась вниз.';
    } else if (a.trend == 1) {
      sub = 'Рынок растёт, но удобного момента для входа нет. Ждём небольшой откат вниз и разворот вверх.';
    } else if (a.trend == -1) {
      sub = 'Рынок падает, но удобного момента для входа нет. Ждём небольшой отскок вверх и разворот вниз.';
    } else {
      sub = 'Рынок топчется на месте, входить рискованно. Лучше подождать.';
    }
    final risk = a.risk;
    final sl = price - planDir * risk;
    final tp = price + planDir * risk * rr;
    final slPct = price == 0 ? 0.0 : risk / price * 100;
    return cardBox(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Сигнал на вход', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: pillCol.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
            child: Text(pill, style: TextStyle(color: pillCol, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 6),
        small(sub),
        if (planDir != 0 && risk > 0) ...[
          const SizedBox(height: 12),
          Row(children: [
            levelTile('ВХОД', fmtPrice(price), 'цена сейчас', Colors.white70),
            levelTile('СТОП', fmtPrice(sl), '−${slPct.toStringAsFixed(2)}%', downC),
            levelTile('ЦЕЛЬ', fmtPrice(tp), '+${(slPct * rr).toStringAsFixed(2)}%', upC),
          ]),
          const SizedBox(height: 8),
          small(hasSignal
              ? 'Стоп — где выходим с небольшим убытком, если ошиблись. Цель — где забираем прибыль.'
              : 'Сигнала на вход нет, это только ориентиры уровней по прогнозу. Не рискуйте больше 1-2% депозита.'),
        ],
      ]),
    );
  }

  Widget marketCard(Analysis a) {
    final trendText = a.trend == 1
        ? '📈 Тренд вверх: цена в целом растёт'
        : a.trend == -1
            ? '📉 Тренд вниз: цена в целом падает'
            : '➡️ Боковик: нет явного направления';
    final strength = a.adx < 20
        ? 'Движение слабое'
        : a.adx < 30
            ? 'Движение умеренное'
            : 'Движение сильное';
    final rsiT = a.rsi > 70
        ? 'Рынок «перегрет»: много покупали, возможен откат вниз'
        : a.rsi < 30
            ? 'Рынок «перепродан»: много продавали, возможен отскок вверх'
            : 'Перегрева нет, настроение нормальное';
    return cardBox(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Что сейчас на рынке', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        small(trendText, c: Colors.white70, s: 13.5),
        const SizedBox(height: 4),
        small('$strength. $rsiT.'),
      ]),
    );
  }

  Widget historyCard(Analysis a) {
    final st = a.stats;
    final spanDays = candles.length < 2 ? 0.0 : (candles.last.t - candles.first.t) / 86400000.0;
    final span = spanDays >= 2 ? '${spanDays.toStringAsFixed(0)} дн.' : '${(spanDays * 24).toStringAsFixed(0)} ч.';
    final good = st.trades >= 10 && st.pf >= 1.1;
    return cardBox(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Как работали сигналы на вход', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (st.trades < 10)
          small('За последние $span таких сигналов было всего ${st.trades} — мало для оценки. Попробуйте режим «Чаще» (⚙️) или другой таймфрейм.',
              c: goldC)
        else ...[
          small('За последние $span было ${st.trades} сигналов: цели достигли ${st.tp}, по стопу закрылись ${st.sl}, ещё ${st.timeout} закрылись по времени.',
              c: Colors.white70),
          const SizedBox(height: 6),
          Text(
              good
                  ? '✅ С учётом комиссий в плюсе (${st.totalR.toStringAsFixed(1)}R)'
                  : '⚠️ С учётом комиссий в минусе (${st.totalR.toStringAsFixed(1)}R). Входить рискованно.',
              style: TextStyle(fontWeight: FontWeight.w700, color: good ? upC : goldC)),
        ],
        const SizedBox(height: 6),
        small('Это статистика прошлого, а не обещание на будущее. 1R = размер риска в одной сделке.', s: 11),
      ]),
    );
  }

  Widget chip(String t, bool sel, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: sel ? goldC : cardC,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(t, style: TextStyle(color: sel ? Colors.black : Colors.white70, fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      );

  Widget roundBtn(IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.only(left: 6),
          decoration: BoxDecoration(color: cardC, shape: BoxShape.circle),
          child: Icon(i, size: 18, color: Colors.white70),
        ),
      );

@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: Text('Мой торговый проект')),
    body: Column(
      children: [
        
        SMCControlPanel(
          onFiltersChanged: (activeFilters, selectedTf) {
           
            print('Выбрано: $selectedTf, фильтры: $activeFilters');
            
           
            setState(() {});
          },
        ),

        
        Expanded(
          child: Container(
            
          ),
        ),
      ],
    ),
  );
}


  
  @override
  Widget build(BuildContext context) {
    final a = an;
    final price = candles.isEmpty ? 0.0 : candles.last.c;
    final name = shortName(symbol);
    final planDir = a.dir != 0 ? a.dir : a.fc.dir;
    final showLvl = a.dir != 0;
    final sl = price - planDir * a.risk;
    final tp = price + planDir * a.risk * rr;
    final dayChg = candles.length > 1 ? (price / candles.first.c - 1) * 100 : 0.0;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
            child: Row(children: [
              GestureDetector(
                onTap: pickCoin,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                  decoration: BoxDecoration(color: cardC, borderRadius: BorderRadius.circular(24)),
                  child: Row(children: [
                    CoinAvatar(name: name, size: 30),
                    const SizedBox(width: 8),
                    Text('$name/USDT', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const Icon(Icons.keyboard_arrow_down, size: 20),
                  ]),
                ),
              ),
              const Spacer(),
              Container(width: 8, height: 8, decoration: BoxDecoration(color: online ? upC : goldC, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(status, style: const TextStyle(fontSize: 11, color: mutedC)),
              IconButton(onPressed: () => showCoinInfo(symbol), icon: const Icon(Icons.info_outline, size: 22)),
              IconButton(onPressed: showSettings, icon: const Icon(Icons.tune, size: 22)),
              IconButton(onPressed: showHelp, icon: const Icon(Icons.help_outline, size: 22)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(price == 0 ? '—' : fmtPrice(price),
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(width: 10),
              if (price != 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text('${dayChg >= 0 ? '+' : ''}${dayChg.toStringAsFixed(2)}% за период на графике',
                      style: TextStyle(fontSize: 11, color: dayChg >= 0 ? upC : downC)),
                ),
              const Spacer(),
              Text(appVersion, style: const TextStyle(fontSize: 10, color: mutedC)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
            child: Row(children: [
              for (final e in tfs.entries) ...[
                chip(e.key, tf == e.value, () {
                  if (tf == e.value) return;
                  tf = e.value;
                  start();
                }),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              roundBtn(Icons.remove, () => setState(() => visibleF = math.min(300.0, visibleF * 1.25))),
              roundBtn(Icons.add, () => setState(() => visibleF = math.max(20.0, visibleF * 0.8))),
              roundBtn(Icons.last_page, () => setState(() => offsetF = 0)),
            ]),
          ),
          Expanded(
            flex: 5,
            child: candles.isEmpty
                ? const Center(child: CircularProgressIndicator(color: goldC))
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
                        painter: ChartPainter(candles, visibleF.round(), offsetF.round(),
                            showLvl ? a.dir : 0, price, sl, tp),
                        size: Size.infinite,
                      ),
                    );
                  }),
          ),
          Expanded(
            flex: 6,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              children: [
                forecastCard(a),
                signalCard(a, price),
                marketCard(a),
                historyCard(a),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                      'Не финансовый совет. Никто не знает будущего точно. Фьючерсы с плечом могут привести к потере всего депозита.',
                      style: TextStyle(fontSize: 10, color: Color(0xFF5C6577))),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ================= Выбор монеты =================
class CoinAvatar extends StatelessWidget {
  final String name;
  final double size;
  const CoinAvatar({super.key, required this.name, required this.size});
  @override
  Widget build(BuildContext context) {
    final hue = (name.codeUnits.fold<int>(0, (a, b) => a * 31 + b) % 360).toDouble();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HSLColor.fromAHSL(1, hue, 0.55, 0.42).toColor(),
      ),
      child: Text(name.substring(0, math.min(2, name.length)),
          style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: Colors.white)),
    );
  }
}

class CoinPicker extends StatefulWidget {
  final String current;
  final void Function(String) onPick;
  final void Function(String) onInfo;
  const CoinPicker({super.key, required this.current, required this.onPick, required this.onInfo});
  @override
  State<CoinPicker> createState() => _CoinPickerState();
}

class _CoinPickerState extends State<CoinPicker> {
  String q = '';
  late Future<Map<String, Map<String, dynamic>>> fut;

  @override
  void initState() {
    super.initState();
    fut = fetchAllTickers();
  }

  @override
  Widget build(BuildContext context) {
    final list = coins
        .where((e) => (e[1] + e[0]).toLowerCase().contains(q.toLowerCase()))
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: mutedC, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: 'Поиск монеты',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: cardC2,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<Map<String, Map<String, dynamic>>>(
              future: fut,
              builder: (c, snap) {
                final data = snap.data ?? {};
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final sym = list[i][0];
                    final nm = shortName(sym);
                    final t = data[sym];
                    final price = double.tryParse('${t?['lastPrice']}');
                    final chg = (double.tryParse('${t?['price24hPcnt']}') ?? 0) * 100;
                    return ListTile(
                      selected: sym == widget.current,
                      leading: CoinAvatar(name: nm, size: 38),
                      title: Text(nm, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(list[i][1], style: const TextStyle(color: mutedC, fontSize: 12)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (price != null)
                          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(fmtPrice(price), style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${chg >= 0 ? '+' : ''}${chg.toStringAsFixed(2)}%',
                                style: TextStyle(fontSize: 12, color: chg >= 0 ? upC : downC)),
                          ]),
                        IconButton(
                          icon: const Icon(Icons.info_outline, size: 20, color: mutedC),
                          onPressed: () => widget.onInfo(sym),
                        ),
                      ]),
                      onTap: () => widget.onPick(sym),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

// ================= График =================
class ChartPainter extends CustomPainter {
  final List<Candle> all;
  final int visible, offset, dir;
  final double last, sl, tp;
  ChartPainter(this.all, this.visible, this.offset, this.dir, this.last, this.sl, this.tp);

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
    final pad = (hi - lo) * 0.06 + 1e-9;
    hi += pad;
    lo -= pad;
    const rightPad = 58.0;
    final cw = size.width - rightPad;
    double y(double p) => size.height * (1 - (p - lo) / (hi - lo));
    final w = cw / math.max(visible, cs.length);

    void tag(String t, double yy, Color bg, Color fg) {
      final tpn = TextPainter(
          text: TextSpan(text: t, style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width - tpn.width - 8, yy - tpn.height / 2 - 2, tpn.width + 6, tpn.height + 4),
          const Radius.circular(4));
      canvas.drawRRect(r, Paint()..color = bg);
      tpn.paint(canvas, Offset(size.width - tpn.width - 5, yy - tpn.height / 2));
    }

    for (var g = 0; g <= 4; g++) {
      final p = lo + (hi - lo) * g / 4;
      canvas.drawLine(Offset(0, y(p)), Offset(cw, y(p)), Paint()..color = Colors.white10);
      final tpn = TextPainter(
          text: TextSpan(text: fmtPrice(p), style: const TextStyle(fontSize: 10, color: mutedC)),
          textDirection: TextDirection.ltr)
        ..layout();
      tpn.paint(canvas, Offset(size.width - tpn.width - 4, y(p) - tpn.height / 2));
    }

    final closes = all.map((e) => e.c).toList();
    final e21 = ema(closes, 21);
    final e50 = ema(closes, 50);

    for (var i = 0; i < cs.length; i++) {
      final c = cs[i];
      final x = i * w + w / 2;
      final up = c.c >= c.o;
      final p = Paint()
        ..color = up ? upC : downC
        ..strokeWidth = 1;
      canvas.drawLine(Offset(x, y(c.h)), Offset(x, y(c.l)), p);
      final top = y(up ? c.c : c.o);
      final bot = y(up ? c.o : c.c);
      canvas.drawRect(
          Rect.fromLTRB(x - w * 0.36, top, x + w * 0.36, bot < top + 1 ? top + 1 : bot),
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
            ..strokeWidth = 1.4);
    }

    line(e21, goldC);
    line(e50, const Color(0xFF4DA3FF));

    void hline(double v, Color col, String t) {
      final p = Paint()
        ..color = col
        ..strokeWidth = 1;
      for (double x = 0; x < cw; x += 10) {
        canvas.drawLine(Offset(x, y(v)), Offset(x + 5, y(v)), p);
      }
      tag(t, y(v), col, Colors.white);
    }

    if (showLevels) {
      hline(sl, downC, 'Стоп');
      hline(tp, upC, 'Цель');
    }
    // текущая цена
    if (offset == 0 && last > lo && last < hi) {
      final col = cs.last.c >= cs.last.o ? upC : downC;
      final p = Paint()
        ..color = col.withOpacity(0.7)
        ..strokeWidth = 1;
      for (double x = 0; x < cw; x += 4) {
        canvas.drawLine(Offset(x, y(last)), Offset(x + 2, y(last)), p);
      }
      tag(fmtPrice(last), y(last), col, Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter old) => true;
}
