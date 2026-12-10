import 'package:flutter/material.dart';
import 'stock_movement_screen.dart';

class StockExitScreen extends StatelessWidget {
  const StockExitScreen({super.key, this.item});
  final Map<String, dynamic>? item;

  @override
  Widget build(BuildContext context) {
    return StockMovementScreen(movementType: 'out', title: '\u0625\u062e\u0631\u0627\u062c \u0645\u062e\u0632\u0648\u0646\u064a', item: item);
  }
}
