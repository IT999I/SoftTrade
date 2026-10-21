import 'package:flutter/material.dart';
import '../models/smc_element_model.dart';

class SMCChartOverlay extends StatelessWidget {
  final List<SMCElement> elements;
  final Map<SMCType, bool> activeFilters;
  final double chartWidth;
  final double chartHeight;
  final double minPrice;
  final double maxPrice;

  const SMCChartOverlay({
    Key? key,
    required this.elements,
    required this.activeFilters,
    required this.chartWidth,
    required this.chartHeight,
    required this.minPrice,
    required this.maxPrice,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Фильтруем элементы на основе выбранных пользователем в панели управления
    final filteredElements = elements.where((el) => activeFilters[el.type] == true).toList();

    return Stack(
      children: filteredElements.map((el) {
        // Переводим ценовые координаты в пиксели экрана
        double topY = _priceToY(el.topPrice);
        double bottomY = _priceToY(el.bottomPrice);
        double y50 = _priceToY(el.level50);

        Color zoneColor = el.isBullish ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2);
        Color borderColor = el.isBullish ? Colors.green : Colors.red;

        return Positioned(
          top: topY < bottomY ? topY : bottomY,
          left: 0,
          right: 50, // Оставляем место под шкалу цен справа
          height: (bottomY - topY).abs(),
          child: Container(
            decoration: BoxDecoration(
              color: zoneColor,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Stack(
              children: [
                // Название блока и таймфрейм
                Positioned(
                  left: 6,
                  top: 2,
                  child: Text(
                    '${el.type.name.toUpperCase()} (${el.timeframe.name.toUpperCase()})',
                    style: TextStyle(color: borderColor, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
                // Уровень 50% (триггерная точка из методички)
                Positioned(
                  top: (y50 - (topY < bottomY ? topY : bottomY)).clamp(0.0, (bottomY - topY).abs()),
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1,
                    color: Colors.blueAccent,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  double _priceToY(double price) {
    if (maxPrice == minPrice) return 0;
    // Масштабирование цены в высоту виджета графика
    return chartHeight * (1 - (price - minPrice) / (maxPrice - minPrice));
  }
}
