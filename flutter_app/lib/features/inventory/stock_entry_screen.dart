import 'package:flutter/material.dart';
import 'stock_movement_screen.dart';

class StockEntryScreen extends StatelessWidget {
  const StockEntryScreen({super.key, this.item});
  final Map<String, dynamic>? item;

  @override
  Widget build(BuildContext context) {
    return StockMovementScreen(movementType: 'in', title: '\u0625\u062f\u062e\u0627\u0644 \u0645\u062e\u0632\u0648\u0646\u064a', item: item);
  }
}
