import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

class OvertimeRequestScreen extends StatefulWidget {
  const OvertimeRequestScreen({super.key});

  @override
  State<OvertimeRequestScreen> createState() => _OvertimeRequestScreenState();
}

class _OvertimeRequestScreenState extends State<OvertimeRequestScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  List<dynamic> _requests = [];
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _hoursController = TextEditingController();
  final _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/overtime');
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/overtime', data: {
        'request_date': _dateController.text,
        'hours': double.tryParse(_hoursController.text) ?? 0,
        'reason': _reasonController.text,
      });
      if (!mounted) return;
      _dateController.clear();
      _hoursController.clear();
      _reasonController.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلب العمل الإضافي')));
      _load();
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر إرسال الطلب';
      if (e is Exception && e.toString().isNotEmpty) message = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      _dateController.text = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب عمل إضافي')),
      body: AsyncStateView(
        loading: _loading,
        error: _error,
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Form(
                key: _formKey,
                child: Column(children: [
                  TextFormField(
                    controller: _dateController,
                    decoration: const InputDecoration(labelText: 'تاريخ العمل الإضافي *', suffixIcon: Icon(Icons.calendar_today)),
                    readOnly: true,
                    onTap: _pickDate,
                    validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _hoursController,
                    decoration: const InputDecoration(labelText: 'عدد الساعات *'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'مطلوب';
                      if ((double.tryParse(v) ?? 0) <= 0) return 'القيمة غير صالحة';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _reasonController,
                    decoration: const InputDecoration(labelText: 'السبب'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
                    label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال الطلب'),
                  ),
                ]),
              ),
              const Divider(height: 32),
              const Text('طلباتي السابقة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              ..._requests.map((r) {
                final m = r as Map<String, dynamic>;
                final matched = (m['biometric_match'] == 1 || m['biometric_match'] == true);
                return Card(
                  child: ListTile(
                    title: Text('${m['request_date']} — ${m['hours']} ساعة'),
                    subtitle: Text('${_statusLabel(m['status']?.toString() ?? '')} • المبلغ: ${m['amount']?.toString() ?? ''}'),
                    trailing: Chip(
                      label: Text(matched ? 'مطابق للبصمة' : 'غير مطابق'),
                      backgroundColor: matched ? Colors.green[100] : Colors.orange[100],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
