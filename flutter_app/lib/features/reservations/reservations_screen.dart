import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/utils/timezone_helper.dart';
import '../../shared/widgets/offline_banner.dart';

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _reservations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/reservations', 'reservations');
      if (!mounted) return;
      setState(() {
        _reservations = ((res.data as Map)['data'] as List?) ?? [];
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل الحجوزات');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openForm() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final guestsCtrl = TextEditingController(text: '2');
    final dateCtrl = TextEditingController(text: BaghdadTime.formatDateTime(BaghdadTime.now().add(const Duration(hours: 2))));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حجز جديد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم العميل')),
          TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'رقم الهاتف')),
          TextField(controller: guestsCtrl, decoration: const InputDecoration(labelText: 'عدد الضيوف'), keyboardType: TextInputType.number),
          TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'الموعد (YYYY-MM-DD HH:MM)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final repo = context.read<CachedRepository>();
              final res = await repo.postOrQueue('/reservations', {
                'customer_name': nameCtrl.text, 'customer_phone': phoneCtrl.text,
                'guests': int.tryParse(guestsCtrl.text) ?? 2, 'reserved_at': dateCtrl.text,
              }, entity: 'reservations');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res.errorMessage ?? 'تم إنشاء الحجز')));
              }
              _load();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _openForm, child: const Icon(Icons.add)),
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
                child: _reservations.isEmpty
                    ? const Center(child: Text('لا توجد حجوزات'))
                    : ListView.separated(
                        itemCount: _reservations.length,
                        separatorBuilder: (a, b) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final r = _reservations[i] as Map;
                          return ListTile(
                            leading: const Icon(Icons.event_seat),
                            title: Text('${r['customer_name']} — ${r['guests']} أشخاص'),
                            subtitle: Text('${r['reserved_at']} • ${r['table_name'] ?? 'بدون طاولة'}'),
                            trailing: Chip(label: Text(r['status'].toString())),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
