import '../models/smc_element_model.dart';

class SMCDetectorService {
  /// Расчет бычьего/медвежьего Ордер Блока (ОБ)
  static SMCElement? detectOrderBlock({
    required List<Map<String, dynamic>> candles, // свечи: open, high, low, close
    required bool isBullish,
    required TMType tf,
    required StopLossMode slMode,
  }) {
    if (candles.length < 5) return null;

    // Поиск последней противоположной свечи перед импульсом
    int targetIndex = -1;
    for (int i = candles.length - 2; i >= 2; i--) {
      bool isGreen = candles[i]['close'] > candles[i]['open'];
      if (isBullish && !isGreen) {
        targetIndex = i; // Последняя падающая свеча перед ростом
        break;
      } else if (!isBullish && isGreen) {
        targetIndex = i; // Последняя растущая свеча перед падением
        break;
      }
    }

    if (targetIndex == -1) return null;

    final obCandle = candles[targetIndex];
    double top = obCandle['high'].toDouble();
    double bottom = obCandle['low'].toDouble();
    double level50 = bottom + (top - bottom) / 2;
    
    // Расчет стоп-лосса (агрессивный по границе, консервативный по экстремуму свинга)
    double stopLoss = isBullish 
        ? (slMode == StopLossMode.aggressive ? bottom : bottom - (top - bottom) * 0.2)
        : (slMode == StopLossMode.aggressive ? top : top + (top - bottom) * 0.2);

    return SMCElement(
      type: SMCType.orderBlock,
      isBullish: isBullish,
      timeframe: tf,
      topPrice: top,
      bottomPrice: bottom,
      level50: level50,
      stopLossPrice: stopLoss,
      timestamp: DateTime.now(),
    );
  }

  /// Расчет Брейкер Блока (пробитый ОБ с импульсом и снятием ликвидности)
  static SMCElement? detectBreakerBlock({
    required List<Map<String, dynamic>> candles,
    required bool isBullish,
    required TMType tf,
    required StopLossMode slMode,
  }) {
    // Логика аналогична ОБ, но активируется при сломе структуры (BOS/MBOS)
    final baseOb = detectOrderBlock(candles: candles, isBullish: !isBullish, tf: tf, slMode: slMode);
    if (baseOb == null) return null;

    return SMCElement(
      type: SMCType.breakerBlock,
      isBullish: isBullish, // Инвертируется при пробое
      timeframe: tf,
      topPrice: baseOb.topPrice,
      bottomPrice: baseOb.bottomPrice,
      level50: baseOb.level50,
      stopLossPrice: baseOb.stopLossPrice,
      timestamp: DateTime.now(),
    );
  }
}
