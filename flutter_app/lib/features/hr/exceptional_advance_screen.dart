import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';

/// شاشة طلب سلفة استثنائية ضمن وحدة الموارد البشرية
class ExceptionalAdvanceScreen extends StatefulWidget {
  const ExceptionalAdvanceScreen({super.key});

  @override
  State<ExceptionalAdvanceScreen> createState() => _ExceptionalAdvanceScreenState();
}

class _ExceptionalAdvanceScreenState extends State<ExceptionalAdvanceScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _template;
  List<dynamic> _employees = [];
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _employeeController = TextEditingController();

  final Map<String, dynamic> _values = {
    'advance_type': 'استثنائية',
    'installments': '1',
  };

  Map<String, dynamic>? _advanceLimit;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadTemplate();
  }

  Future<void> _loadTemplate() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/workflows/templates');
      final body = res.data as Map<String, dynamic>;
      final all = (body['data'] as List?) ?? [];
      final template = all.cast<Map<String, dynamic>>().firstWhere(
        (t) => t['code'] == 'hr_exceptional_advance',
        orElse: () => <String, dynamic>{},
      );
      if (template.isEmpty) {
        setState(() { _error = 'قالب السلفة الاستثنائية غير متاح'; _loading = false; });
        return;
      }
      final detailRes = await api.get('/workflows/templates/${template['id']}');
      final detail = detailRes.data as Map<String, dynamic>;
      final data = detail['data'] as Map<String, dynamic>;
      setState(() {
        _template = data;
        _employees = data['employees'] ?? [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = 'تعذر تحميل البيانات: ${e.toString()}'; _loading = false; });
    }
  }

  Future<void> _onEmployeeChanged(int? employeeId, String? employeeName) async {
    if (employeeId == null) {
      setState(() {
        _values['employee_id'] = null;
        _values['employee_name'] = null;
        _advanceLimit = null;
        _employeeController.text = '';
      });
      return;
    }
    setState(() {
      _values['employee_id'] = employeeId.toString();
      _values['employee_name'] = employeeName;
      _advanceLimit = null;
      _employeeController.text = employeeName ?? '';
    });
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/employees/$employeeId/advance-limit');
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() { _advanceLimit = body['data'] as Map<String, dynamic>?; });
    } catch (e) {
      // ignore: generic fallback message shown when no limit
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final limit = _advanceLimit;
    final salary = (limit?['salary'] as num?)?.toDouble() ?? 0.0;
    if (salary <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(limit?['error']?.toString() ?? 'لا يمكن إرسال الطلب: لم يُعثر على راتب مسجل للموظف')),
      );
      return;
    }

    final amount = double.tryParse(_values['amount']?.toString() ?? '') ?? 0.0;
    final remaining = (limit?['remaining'] as num?)?.toDouble() ?? 0.0;
    if (amount > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('المبلغ أعلى من المسموح: $remaining')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      final res = await api.post('/workflows/requests', data: {
        'template_id': _template!['id'],
        'title': _template!['name']?.toString() ?? 'طلب سلفة استثنائية',
        'fields': _values,
      });
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم إرسال الطلب: ${body['request_no'] ?? ''}')),
        );
        context.go('/hr');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['error']?.toString() ?? 'فشل إرسال الطلب')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الطلب: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildEmployeeSelector() {
    return TextFormField(
      readOnly: true,
      controller: _employeeController,
      decoration: const InputDecoration(labelText: 'الموظف *'),
      validator: (_) => _values['employee_id'] == null ? 'مطلوب' : null,
      onTap: _showEmployeePicker,
    );
  }

  void _showEmployeePicker() {
    final all = List<Map<String, dynamic>>.from(_employees.cast<Map<String, dynamic>>());
    List<Map<String, dynamic>> filtered = List.from(all);
    _searchController.clear();
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('اختر موظف'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(hintText: 'بحث بالاسم أو الكود'),
                      onChanged: (v) {
                        setDialogState(() {
                          filtered = all.where((e) {
                            final name = (e['full_name'] ?? '').toString().toLowerCase();
                            final code = (e['emp_code'] ?? '').toString().toLowerCase();
                            return name.contains(v.toLowerCase()) || code.contains(v.toLowerCase());
                          }).toList();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 300,
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final e = filtered[i];
                          return ListTile(
                            title: Text(e['full_name']?.toString() ?? ''),
                            subtitle: Text(e['emp_code']?.toString() ?? ''),
                            onTap: () {
                              _onEmployeeChanged(e['id'] as int, e['full_name']?.toString());
                              Navigator.of(ctx).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAdvanceTypeSelector() {
    return DropdownButtonFormField<String>(
      initialValue: _values['advance_type']?.toString(),
      decoration: const InputDecoration(labelText: 'نوع السلفة *'),
      isExpanded: true,
      items: const [
        DropdownMenuItem(value: 'استثنائية', child: Text('استثنائية')),
        DropdownMenuItem(value: 'طويلة الأجل', child: Text('طويلة الأجل')),
      ],
      onChanged: (v) => setState(() => _values['advance_type'] = v),
      validator: (v) => v == null ? 'مطلوب' : null,
      onSaved: (v) => _values['advance_type'] = v,
    );
  }

  Widget _buildInstallmentsField() {


    return TextFormField(
      decoration: const InputDecoration(labelText: 'عدد الأقساط *'),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      initialValue: _values['installments']?.toString(),
      onSaved: (v) => _values['installments'] = v,
      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
    );
  }

  Widget _buildAmountField() {
    final limit = _advanceLimit;
    final salary = (limit?['salary'] as num?)?.toDouble() ?? 0.0;
    final max = (limit?['max'] as num?)?.toDouble() ?? 0.0;
    final remaining = (limit?['remaining'] as num?)?.toDouble() ?? 0.0;
    final error = limit?['error'] as String?;
    final helperText = salary > 0
        ? 'الراتب: $salary | الحد الأقصى (25%): $max | المتبقي: $remaining'
        : (error ?? 'اختر موظف لعرض الحد المسموح');
    return TextFormField(
      decoration: InputDecoration(labelText: 'المبلغ *', helperText: helperText),
      keyboardType: TextInputType.number,
      onSaved: (v) => _values['amount'] = v,
      validator: (v) {
        if (v == null || v.isEmpty) return 'مطلوب';
        final val = double.tryParse(v) ?? 0.0;
        if (val <= 0) return 'المبلغ غير صالح';
        if (salary > 0 && val > remaining) return 'المبلغ أعلى من المسموح: $remaining';
        return null;
      },
    );
  }

  Widget _buildReasonField() {
    return TextFormField(
      decoration: const InputDecoration(labelText: 'السبب *'),
      maxLines: 3,
      onSaved: (v) => _values['reason'] = v,
      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب سلفة استثنائية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildEmployeeSelector(),
                      const SizedBox(height: 16),
                      _buildAdvanceTypeSelector(),
                      const SizedBox(height: 16),
                      _buildInstallmentsField(),
                      const SizedBox(height: 16),
                      _buildAmountField(),
                      const SizedBox(height: 16),
                      _buildReasonField(),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _submitting ? null : _submit,
                        icon: _submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send),
                        label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال الطلب'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
