import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/offline_banner.dart';

class PurchasingScreen extends StatefulWidget {
  const PurchasingScreen({super.key});

  @override
  State<PurchasingScreen> createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _requests = [];
  List<dynamic> _orders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final reqRes = await repo.getJson('/purchasing/requests', 'purchase_requests');
      final ordRes = await repo.getJson('/purchasing/orders', 'purchase_orders');
      if (!mounted) return;
      setState(() {
        _requests = ((reqRes.data as Map)['data'] as List?) ?? [];
        _orders = ((ordRes.data as Map)['data'] as List?) ?? [];
        _offlineNotice = (reqRes.fromCache || ordRes.fromCache) ? reqRes.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل بيانات المشتريات');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          const Material(color: Colors.white, child: TabBar(tabs: [
            Tab(text: 'طلبات الشراء'), Tab(text: 'أوامر الشراء'),
          ])),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              onRetry: _load,
              child: TabBarView(children: [
                _list(_requests, (r) => '${r['request_no']} — ${r['department'] ?? ''}',
                    (r) => 'الحالة: ${r['status']} • الطالب: ${r['requester'] ?? ''}'),
                _list(_orders, (o) => '${o['po_no']} — ${o['supplier_name'] ?? ''}',
                    (o) => 'الحالة: ${o['status']} • الإجمالي: ${o['total']}'),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<dynamic> items, String Function(Map) title, String Function(Map) subtitle) {
    if (items.isEmpty) return const Center(child: Text('لا توجد بيانات'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (a, b) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final item = items[i] as Map;
          return ListTile(title: Text(title(item)), subtitle: Text(subtitle(item)));
        },
      ),
    );
  }
}
