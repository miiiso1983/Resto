import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _orders = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/kitchen/orders', 'kitchen_orders');
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _orders = (body['orders'] as List?) ?? [];
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!silent && mounted) setState(() => _error = 'تعذر تحميل شاشة المطبخ');
    } finally {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateItemStatus(int itemId, String status) async {
    final api = context.read<ApiClient>();
    try {
      await api.post('/kitchen/item/$itemId/status', data: {'status': status});
      _load(silent: true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر التحديث، تحقق من الاتصال')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              onRetry: _load,
              child: _orders.isEmpty
                  ? const Center(child: Text('لا توجد طلبات نشطة'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(10),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 320, mainAxisExtent: 260, mainAxisSpacing: 10, crossAxisSpacing: 10),
                      itemCount: _orders.length,
                      itemBuilder: (context, i) {
                        final o = _orders[i] as Map;
                        final overdue = o['overdue'] == true;
                        final items = (o['items'] as List?) ?? [];
                        return Card(
                          color: overdue ? const Color(0xFFFEE2E2) : null,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${o['order_no']} — ${o['table_name'] ?? o['order_type']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('${o['elapsed']} دقيقة', style: TextStyle(color: overdue ? Colors.red : Colors.grey)),
                                const Divider(),
                                Expanded(
                                  child: ListView(
                                    children: items.map((it) {
                                      final m = it as Map;
                                      return ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        title: Text('${m['name']} × ${m['qty']}'),
                                        subtitle: Text(m['status'].toString()),
                                        trailing: PopupMenuButton<String>(
                                          onSelected: (s) => _updateItemStatus(m['item_id'] as int, s),
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(value: 'preparing', child: Text('قيد التحضير')),
                                            PopupMenuItem(value: 'ready', child: Text('جاهز')),
                                            PopupMenuItem(value: 'served', child: Text('تم التقديم')),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
