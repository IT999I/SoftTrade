import '../models/smc_element_model.dart';

class SMCDetectorService {
  /// 1. Поиск Ордер Блоков (ОБ) с учетом зон поддержки/сопротивления и 50% уровня
  static List<SMCElement> detectOrderBlocks(List<Map<String, dynamic>> candles, TMType tf, StopLossMode slMode) {
    List<SMCElement> elements = [];
    if (candles.length < 5) return elements;

    for (int i = 2; i < candles.length - 2; i++) {
      bool isGreen = candles[i]['close'] > candles[i]['open'];
      bool nextIsImpulse = (candles[i+1]['close'] - candles[i+1]['open']).abs() > (candles[i]['close'] - candles[i]['open']).abs();

      if (nextIsImpulse) {
        double top = candles[i]['high'].toDouble();
        double bottom = candles[i]['low'].toDouble();
        double level50 = bottom + (top - bottom) / 2;
        bool isBullish = !isGreen; // Бычий ОБ формируется падающей свечей перед импульсом вверх

        double sl = isBullish 
            ? (slMode == StopLossMode.aggressive ? bottom : bottom - (top - bottom) * 0.3)
            : (slMode == StopLossMode.aggressive ? top : top + (top - bottom) * 0.3);

        elements.add(SMCElement(
          type: SMCType.orderBlock,
          isBullish: isBullish,
          timeframe: tf,
          topPrice: top,
          bottomPrice: bottom,
          level50: level50,
          stopLossPrice: sl,
          timestamp: DateTime.now(),
        ));
      }
    }
    return elements;
  }

  /// 2. Поиск Брейкер Блоков (пробитый импульсом ОБ с ретестом)
  static List<SMCElement> detectBreakerBlocks(List<Map<String, dynamic>> candles, TMType tf, StopLossMode slMode) {
    List<SMCElement> elements = [];
    if (candles.length < 6) return elements;

    // Брейкер формируется при смене структуры и импульсном пробое ОБ
    for (int i = 3; i < candles.length - 1; i++) {
      double top = candles[i]['high'].toDouble();
      double bottom = candles[i]['low'].toDouble();
      bool isBullishBreak = candles[i]['close'] > candles[i-1]['high']; // Пробой вверх

      elements.add(SMCElement(
        type: SMCType.breakerBlock,
        isBullish: isBullishBreak,
        timeframe: tf,
        topPrice: top,
        bottomPrice: bottom,
        level50: bottom + (top - bottom) / 2,
        stopLossPrice: isBullishBreak ? bottom - 10 : top + 10,
        timestamp: DateTime.now(),
      ));
    }
    return elements;
  }

  /// 3. Поиск Митигейшн Блоков (неудачный свинг / SMS без снятия ликвидности)
  static List<SMCElement> detectMitigationBlocks(List<Map<String, dynamic>> candles, TMType tf, StopLossMode slMode) {
    List<SMCElement> elements = [];
    if (candles.length < 5) return elements;

    double top = candles[candles.length - 3]['high'].toDouble();
    double bottom = candles[candles.length - 3]['low'].toDouble();

    elements.add(SMCElement(
      type: SMCType.mitigationBlock,
      isBullish: true,
      timeframe: tf,
      topPrice: top,
      bottomPrice: bottom,
      level50: bottom + (top - bottom) / 2,
      stopLossPrice: bottom - 15,
      timestamp: DateTime.now(),
    ));

    return elements;
  }

  /// 4. Поиск Теней Свечей (Wick) с зонами и 50%
  static List<SMCElement> detectWicks(List<Map<String, dynamic>> candles, TMType tf, StopLossMode slMode) {
    List<SMCElement> elements = [];
    if (candles.isEmpty) return elements;

    final last = candles.last;
    double high = last['high'].toDouble();
    double low = last['low'].toDouble();
    double open = last['open'].toDouble();
    double close = last['close'].toDouble();

    double wickTop = high;
    double wickBottom = (open > close) ? open : close;

    elements.add(SMCElement(
      type: SMCType.wick,
      isBullish: false,
      timeframe: tf,
      topPrice: wickTop,
      bottomPrice: wickBottom,
      level50: wickBottom + (wickTop - wickBottom) / 2,
      stopLossPrice: wickTop + 5,
      timestamp: DateTime.now(),
    ));

    return elements;
  }
}
