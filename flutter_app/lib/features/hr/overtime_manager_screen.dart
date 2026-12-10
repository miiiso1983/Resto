import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

class OvertimeManagerScreen extends StatefulWidget {
  const OvertimeManagerScreen({super.key});

  @override
  State<OvertimeManagerScreen> createState() => _OvertimeManagerScreenState();
}

class _OvertimeManagerScreenState extends State<OvertimeManagerScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _requests = [];
  final Map<int, bool> _processing = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/overtime/pending');
      final body = res.data as Map<String, dynamic>;
      setState(() {
        _requests = (body['data'] as List?) ?? [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'تعذر تحميل الطلبات: ${e.toString()}'; _loading = false; });
    }
  }

  Future<void> _decide(int id, String decision) async {
    setState(() => _processing[id] = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/overtime/$id/decide', data: {'decision': decision, 'notes': ''});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(decision == 'approved' ? 'تمت الموافقة' : 'تم الرفض'),
      ));
      _load();
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر تنفيذ القرار';
      if (e is Exception && e.toString().isNotEmpty) message = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _processing.remove(id));
    }
  }

  String _statusLabel(String status) {
    return {
      'pending': 'بانتظار المدير المباشر',
      'manager_approved': 'بانتظار مدير المدير',
      'fully_approved': 'معتمد نهائياً',
      'rejected': 'مرفوض',
      'expired': 'منتهي الصلاحية',
    }[status] ?? status;
  }

  String _attendanceText(List<dynamic> attendance) {
    if (attendance.isEmpty) return 'لا توجد سجلات بصمة';
    return attendance.map((a) {
      final m = a as Map<String, dynamic>;
      return '${m['check_type'] == 'in' ? 'دخول' : 'خروج'} ${m['checked_at']?.toString() ?? ''}';
    }).join(' / ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اعتماد العمل الإضافي')),
      body: AsyncStateView(
        loading: _loading,
        error: _error,
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: _requests.isEmpty
              ? const Center(child: Text('لا توجد طلبات معلقة'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _requests.length,
                  itemBuilder: (context, i) {
                    final m = _requests[i] as Map<String, dynamic>;
                    final id = m['id'] as int;
                    final matched = (m['biometric_match'] == 1 || m['biometric_match'] == true);
                    final canDecide = m['can_decide'] == true;
                    final processing = _processing[id] == true;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${m['full_name']?.toString() ?? ''} (${m['emp_code']?.toString() ?? ''})',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('${_statusLabel(m['status']?.toString() ?? '')} • ${m['step_title']?.toString() ?? ''}'),
                            const SizedBox(height: 4),
                            Text('التاريخ: ${m['request_date']} • الساعات المطلوبة: ${m['hours']} • المبلغ: ${m['amount']?.toString() ?? ''}'),
                            Text('الساعات الفعلية: ${m['biometric_hours']?.toString() ?? ''}'),
                            Text('البصمة: ${_attendanceText((m['attendance'] as List?) ?? [])}', style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 8),
                            Row(children: [
                              Chip(
                                label: Text(matched ? 'مطابق للبصمة' : 'غير مطابق'),
                                backgroundColor: matched ? Colors.green[100] : Colors.orange[100],
                              ),
                              const Spacer(),
                              if (canDecide && !processing) ...[
                                OutlinedButton(
                                  onPressed: () => _decide(id, 'rejected'),
                                  child: const Text('رفض'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () => _decide(id, 'approved'),
                                  child: const Text('موافقة'),
                                ),
                              ],
                              if (processing) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                            ]),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
