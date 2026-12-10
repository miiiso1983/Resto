import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/auth_provider.dart';
/// شاشة طلب تغيير وردية من قبل الموظف
class ShiftRequestScreen extends StatefulWidget {
  const ShiftRequestScreen({super.key});

  @override
  State<ShiftRequestScreen> createState() => _ShiftRequestScreenState();
}

class _ShiftRequestScreenState extends State<ShiftRequestScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _shifts = [];
  int? _templateId;
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _values = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final shiftsRes = await api.get('/shifts');
      final tplRes = await api.get('/workflows/templates');
      final tplList = ((tplRes.data as Map)['data'] as List?) ?? [];
      final tpl = tplList.cast<Map<String, dynamic>>().firstWhere(
        (t) => t['code'] == 'hr_shift_change',
        orElse: () => <String, dynamic>{},
      );
      if (!mounted) return;
      setState(() {
        _shifts = List<Map<String, dynamic>>.from((shiftsRes.data as Map)['data'] ?? []);
        _templateId = tpl['id'] as int?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'تعذر تحميل البيانات: ${e.toString()}'; _loading = false; });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _values['shift_date'] = DateFormat('yyyy-MM-dd').format(picked));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final user = context.read<AuthProvider>().user;
    if ((user?['employee_id'] as int?) == null || _templateId == null || _values['shift_date'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('بيانات الموظف أو القالب غير متاحة')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      final res = await api.post('/workflows/requests', data: {
        'template_id': _templateId,
        'title': 'طلب تغيير وردية',
        'fields': {
          'employee_id': user!['employee_id'].toString(),
          'employee_name': user['employee_name']?.toString(),
          'shift_id': _values['shift_id']?.toString(),
          'shift_name': _values['shift_name']?.toString(),
          'shift_date': _values['shift_date'],
          'reason': _values['reason']?.toString(),
        },
      });
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إرسال الطلب: ${body['request_no'] ?? ''}')));
        context.go('/hr');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(body['error']?.toString() ?? 'فشل إرسال الطلب')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال الطلب: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب تغيير وردية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'تاريخ الوردية *'),
                          child: Text(_values['shift_date']?.toString() ?? 'اختر التاريخ'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(labelText: 'الوردية *'),
                        isExpanded: true,
                        items: _shifts.map((s) => DropdownMenuItem<int>(value: s['id'] as int, child: Text('${s['name']} (${s['start_time']} - ${s['end_time']})'))).toList(),
                        onChanged: (v) => setState(() { _values['shift_id'] = v; _values['shift_name'] = _shifts.firstWhere((s) => s['id'] == v)['name']; }),
                        validator: (v) => v == null ? 'مطلوب' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'السبب *'),
                        maxLines: 3,
                        onSaved: (v) => _values['reason'] = v,
                        validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _submitting ? null : _submit,
                        icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
                        label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال الطلب'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
