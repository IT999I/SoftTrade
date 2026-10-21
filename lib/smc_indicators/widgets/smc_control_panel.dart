import 'package:flutter/material.dart';
import '../models/smc_element_model.dart';

class SMCControlPanel extends StatefulWidget {
  final Function(Map<SMCType, bool> activeFilters, TMType selectedTf) onFiltersChanged;

  const SMCControlPanel({Key? key, required this.onFiltersChanged}) : super(key: key);

  @override
  _SMCControlPanelState createState() => _SMCControlPanelState();
}

class _SMCControlPanelState extends State<SMCControlPanel> {
  final Map<SMCType, bool> _filters = {
    SMCType.orderBlock: true,
    SMCType.breakerBlock: false,
    SMCType.mitigationBlock: false,
    SMCType.wick: false,
  };

  TMType _selectedTf = TMType.h4;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8.0),
      color: Colors.grey[900],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Выбор таймфрейма
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: TMType.values.map((tf) {
              return ChoiceChip(
                label: Text(tf.name.toUpperCase()),
                selected: _selectedTf == tf,
                onSelected: (selected) {
                  setState(() => _selectedTf = tf);
                  widget.onFiltersChanged(_filters, _selectedTf);
                },
              );
            }).toList(),
          ),
          const Divider(color: Colors.grey),
          // Переключатели индикаторов (предотвращает хаос и нагромождение на графике)
          Wrap(
            spacing: 8.0,
            children: _filters.keys.map((type) {
              return FilterChip(
                label: Text(_getTypeName(type)),
                selected: _filters[type]!,
                onSelected: (bool selected) {
                  setState(() => _filters[type] = selected);
                  widget.onFiltersChanged(_filters, _selectedTf);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _getTypeName(SMCType type) {
    switch (type) {
      case SMCType.orderBlock: return 'Ордер Блоки (OB)';
      case SMCType.breakerBlock: return 'Брейкеры (BB)';
      case SMCType.mitigationBlock: return 'Митигейшн (MB)';
      case SMCType.wick: return 'Тени свечей (Wick)';
    }
  }
}
