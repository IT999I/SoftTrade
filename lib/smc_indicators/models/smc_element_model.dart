enum SMCType { orderBlock, breakerBlock, mitigationBlock, wick }
enum TMType { m15, h1, h4, d1, w1 }
enum StopLossMode { aggressive, conservative }

class SMCElement {
  final SMCType type;
  final bool isBullish; // true - бычий, false - медвежий
  final TMType timeframe;
  final double topPrice;
  final double bottomPrice;
  final double level50;
  final double stopLossPrice;
  final DateTime timestamp;
  bool isTested;

  SMCElement({
    required this.type,
    required this.isBullish,
    required this.timeframe,
    required this.topPrice,
    required this.bottomPrice,
    required this.level50,
    required this.stopLossPrice,
    required this.timestamp,
    this.isTested = false,
  });
}
