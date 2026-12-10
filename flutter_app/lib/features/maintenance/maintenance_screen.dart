import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/offline_banner.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _requests = [];

  static const _statusLabels = {
    'pending': 'معلق',
    'assigned': 'معين',
    'in_progress': 'قيد التنفيذ',
    'completed': 'منتهي',
    'confirmed': 'تم التأكيد',
    'cancelled': 'ملغى',
  };

  static const _statusColors = {
    'pending': Colors.orange,
    'assigned': Colors.blue,
    'in_progress': Colors.deepPurple,
    'completed': Colors.green,
    'confirmed': Colors.teal,
    'cancelled': Colors.red,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/api/maintenance', 'maintenance');
      if (!mounted) return;
      final data = res.data as Map<String, dynamic>;
      setState(() {
        _requests = (data['data'] as List?) ?? [];
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل طلبات الصيانة');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: Column(
          children: [
            OfflineBanner(message: _offlineNotice),
            Expanded(
              child: AsyncStateView(
                loading: _loading,
                error: _error,
                onRetry: _load,
                child: _requests.isEmpty
                    ? const Center(child: Text('لا توجد طلبات صيانة'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _requests.length,
                        itemBuilder: (context, i) {
                          final r = _requests[i] as Map;
                          final status = r['status']?.toString() ?? 'pending';
                          return Card(
                            child: ListTile(
                              onTap: () => context.push('/maintenance/${r['id']}'),
                              title: Text(r['title']?.toString() ?? '—'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('الجهاز: ${r['device_name'] ?? '—'}'),
                                  Text('صاحب الطلب: ${r['requester_name'] ?? '—'}'),
                                  if (r['assigned_name'] != null) Text('المعين: ${r['assigned_name']}'),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Chip(
                                    label: Text(_statusLabels[status] ?? status),
                                    backgroundColor: _statusColors[status]?.withValues(alpha: 0.15),
                                    labelStyle: TextStyle(color: _statusColors[status]),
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
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/maintenance/create'),
        icon: const Icon(Icons.add),
        label: const Text('طلب صيانة'),
      ),
    );
  }
}
