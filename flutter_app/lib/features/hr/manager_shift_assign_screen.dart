import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_client.dart';
/// شاشة المدير لتعيين وردية محددة ليوم معين لأحد مرؤوسيه
class ManagerShiftAssignScreen extends StatefulWidget {
  const ManagerShiftAssignScreen({super.key});

  @override
  State<ManagerShiftAssignScreen> createState() => _ManagerShiftAssignScreenState();
}

class _ManagerShiftAssignScreenState extends State<ManagerShiftAssignScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _shifts = [];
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
      final empRes = await api.get('/employees', query: {'subordinates': '1'});
      final shiftRes = await api.get('/shifts');
      if (!mounted) return;
      setState(() {
        _employees = List<Map<String, dynamic>>.from((empRes.data as Map)['data'] ?? []);
        _shifts = List<Map<String, dynamic>>.from((shiftRes.data as Map)['data'] ?? []);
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
    if (picked != null) {
      setState(() => _values['shift_date'] = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final employeeId = _values['employee_id'] as int?;
    final shiftId = _values['shift_id'] as int?;
    final shiftDate = _values['shift_date']?.toString();
    if (employeeId == null || shiftId == null || shiftDate == null || shiftDate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى تعبئة جميع الحقول')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      final res = await api.post('/employee-shifts', data: {
        'employee_id': employeeId,
        'shift_id': shiftId,
        'shift_date': shiftDate,
      });
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعيين الوردية')));
        context.go('/hr');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(body['error']?.toString() ?? 'فشل تعيين الوردية')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تعيين الوردية: ${e.toString()}')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعيين وردية للموظف')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _employees.isEmpty
                  ? const Center(child: Text('لا يوجد مرؤوسون متاحون'))
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          DropdownButtonFormField<int>(
                            decoration: const InputDecoration(labelText: 'الموظف *'),
                            isExpanded: true,
                            items: _employees.map((e) => DropdownMenuItem<int>(
                              value: e['id'] as int,
                              child: Text(e['full_name']?.toString() ?? ''),
                            )).toList(),
                            onChanged: (v) => setState(() => _values['employee_id'] = v),
                            validator: (v) => v == null ? 'مطلوب' : null,
                          ),
                          const SizedBox(height: 16),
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
                            items: _shifts.map((s) => DropdownMenuItem<int>(
                              value: s['id'] as int,
                              child: Text('${s['name']} (${s['start_time']} - ${s['end_time']})'),
                            )).toList(),
                            onChanged: (v) => setState(() => _values['shift_id'] = v),
                            validator: (v) => v == null ? 'مطلوب' : null,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _submitting ? null : _submit,
                            icon: _submitting
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.save),
                            label: Text(_submitting ? 'جاري الحفظ...' : 'حفظ الوردية'),
                          ),
                        ],
                      ),
                    ),
    );
  }
}
