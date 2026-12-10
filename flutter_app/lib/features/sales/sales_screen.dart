import 'package:flutter/material.dart';
import 'orders_tab.dart';
import 'pos_tab.dart';

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const Material(
            color: Colors.white,
            child: TabBar(
              tabs: [
                Tab(text: 'الطلبات', icon: Icon(Icons.receipt_long)),
                Tab(text: 'نقطة البيع', icon: Icon(Icons.point_of_sale)),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [OrdersTab(), PosTab()],
            ),
          ),
        ],
      ),
    );
  }
}
