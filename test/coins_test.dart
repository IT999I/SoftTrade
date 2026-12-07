import 'package:crypto_signals/main.dart';
import 'package:flutter_test/flutter_test.dart';

const added = [
  '1000PEPEUSDT', 'WIFUSDT', 'ENAUSDT', 'HYPEUSDT', 'WLDUSDT', 'SEIUSDT', 'ONDOUSDT', 'TIAUSDT',
  'FETUSDT', 'RENDERUSDT', '1000BONKUSDT', 'TRUMPUSDT', 'FARTCOINUSDT', 'VIRTUALUSDT', 'JUPUSDT',
];

void main() {
  final syms = coins.map((e) => e[0]).toList();

  test('all 15 high-volume coins are in the list', () {
    for (final s in added) {
      expect(syms, contains(s));
    }
    expect(syms.length, 45);
  });

  test('no duplicates and every symbol is a USDT perpetual', () {
    expect(syms.toSet().length, syms.length);
    expect(syms.every((s) => s.endsWith('USDT')), isTrue);
  });

  test('every coin has a description', () {
    for (final s in syms) {
      expect(about[shortName(s)], isNotNull, reason: s);
    }
  });

  test('picker hides coins Bybit does not list once tickers are loaded', () {
    final t = {'BTCUSDT': <String, dynamic>{}, 'WIFUSDT': <String, dynamic>{}};
    expect(visibleCoins('', t).map((e) => e[0]), ['BTCUSDT', 'WIFUSDT']);
  });

  test('picker shows the whole list when tickers did not load', () {
    expect(visibleCoins('', const {}).length, coins.length);
  });

  test('picker search matches name or symbol', () {
    expect(visibleCoins('pepe', const {}).map((e) => e[0]), ['1000PEPEUSDT']);
    expect(visibleCoins('Hyperliquid', const {}).map((e) => e[0]), ['HYPEUSDT']);
  });
}
