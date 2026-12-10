import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/barcode_scanner.dart';
import '../../shared/widgets/offline_banner.dart';

class CustodyIssueScreen extends StatefulWidget {
  const CustodyIssueScreen({super.key, this.item});
  final Map<String, dynamic>? item;

  @override
  State<CustodyIssueScreen> createState() => _CustodyIssueScreenState();
}

class _CustodyIssueScreenState extends State<CustodyIssueScreen> {
  final _codeCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  Map<String, dynamic>? _item;
  int? _warehouseId;
  int? _employeeId;
  String? _department;
  String _custodianType = 'employee';
  Future<Map<String, List<Map<String, dynamic>>>>? _optionsFuture;
  bool _submitting = false;
  String? _error;
  String? _offlineNotice;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    if (_item != null && _item!['category_type'] == 'clothing') _custodianType = 'employee';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _optionsFuture ??= _loadOptions();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _loadOptions() async {
    final repo = context.read<CachedRepository>();
    final employees = await repo.getJson('/employees', 'employees');
    final departments = await repo.getJson('/departments', 'departments');
    final warehouses = await repo.getJson('/warehouses', 'warehouses');
    return {
      'employees': ((employees.data['data'] as List?) ?? []).map((e) => e as Map<String, dynamic>).toList(),
      'departments': ((departments.data['data'] as List?) ?? []).map((e) => e as Map<String, dynamic>).toList(),
      'warehouses': ((warehouses.data['data'] as List?) ?? []).map((e) => e as Map<String, dynamic>).toList(),
    };
  }

  Future<void> _lookup(String code) async {
    setState(() { _error = null; _item = null; _offlineNotice = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/inventory/barcode', 'inventory_barcode_$code', query: {'code': code});
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        setState(() {
          _item = body['data'] as Map<String, dynamic>?;
          if (_item!['category_type'] == 'clothing') _custodianType = 'employee';
          _offlineNotice = res.fromCache ? res.errorMessage : null;
        });
      } else {
        setState(() => _error = body['error']?.toString() ?? '\u0635\u0646\u0641 \u063a\u064a\u0631 \u0645\u0648\u062c\u0648\u062f');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '\u062a\u0639\u0630\u0651\u0631 \u0627\u0644\u0628\u062d\u062b');
    }
  }

  Future<void> _submit() async {
    if (_item == null || _warehouseId == null || _qtyCtrl.text.trim().isEmpty) return;
    setState(() { _submitting = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final payload = {
        'barcode': _item!['barcode'],
        'qty': double.tryParse(_qtyCtrl.text) ?? 1,
        'unit_id': _item!['unit_id'],
        'warehouse_id': _warehouseId,
        'custodian_type': _custodianType,
        'employee_id': _custodianType == 'employee' ? _employeeId : null,
        'department': _custodianType == 'department' ? _department : null,
      };
      final res = await repo.postOrQueue('/custody/issue', payload, entity: 'custody_issue');
      if (!mounted) return;
      if (res.data?['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0639\u0647\u062f\u0629')));
        Navigator.of(context).pop();
      } else {
        setState(() => _error = res.errorMessage ?? res.data?['error']?.toString() ?? '\u0641\u0634\u0644 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0639\u0647\u062f\u0629');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '\u062a\u0639\u0630\u0651\u0631 \u0627\u0644\u0625\u0631\u0633\u0627\u0644');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isClothing = _item?['category_type'] == 'clothing';
    return Scaffold(
      appBar: AppBar(title: const Text('\u062a\u0633\u0644\u064a\u0645 \u0639\u0647\u062f\u0629')),
      body: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          Expanded(
            child: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
              future: _optionsFuture,
              builder: (context, snap) {
                final employees = snap.data?['employees'] ?? [];
                final departments = snap.data?['departments'] ?? [];
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_item == null)
                      Row(
                        children: [
                          Expanded(child: TextField(controller: _codeCtrl, decoration: const InputDecoration(labelText: '\u0628\u0627\u0631\u0643\u0648\u062f \u0627\u0644\u0635\u0646\u0641'))),
                          BarcodeScanButton(onCode: (code) { _codeCtrl.text = code; _lookup(code); }),
                          IconButton(icon: const Icon(Icons.search), onPressed: () => _lookup(_codeCtrl.text.trim())),
                        ],
                      ),
                    if (_item != null)
                      Card(
                        child: ListTile(
                          title: Text(_item!['name']?.toString() ?? ''),
                          subtitle: Text('${(_item!['category_type'] ?? '')} \u2022 ${(_item!['unit_name'] ?? '')}'),
                          trailing: IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _item = null)),
                        ),
                      ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: _warehouseId,
                      decoration: const InputDecoration(labelText: '\u0627\u0644\u0645\u062e\u0632\u0646'),
                      items: (snap.data?['warehouses'] ?? []).map((w) => DropdownMenuItem<int>(value: w['id'] as int, child: Text(w['name'].toString()))).toList(),
                      onChanged: (v) => setState(() => _warehouseId = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _qtyCtrl,
                      decoration: InputDecoration(labelText: '\u0627\u0644\u0643\u0645\u064a\u0629 ${_item != null ? '(${_item!['unit_name'] ?? ''})' : ''}'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                    const SizedBox(height: 12),
                    if (!isClothing)
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'employee', label: Text('\u0645\u0648\u0638\u0651\u0641')),
                          ButtonSegment(value: 'department', label: Text('\u0642\u0633\u0645')),
                        ],
                        selected: {_custodianType},
                        onSelectionChanged: (v) => setState(() { _custodianType = v.first; _employeeId = null; _department = null; }),
                      ),
                    if (isClothing) const Text('\u0627\u0644\u0645\u0644\u0627\u0628\u0633 \u062a\u064f\u0633\u0644\u0651\u0645 \u0641\u0642\u0637 \u0644\u0645\u0648\u0638\u0651\u0641', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 12),
                    if (_custodianType == 'employee')
                      DropdownButtonFormField<int>(
                        initialValue: _employeeId,
                        decoration: const InputDecoration(labelText: '\u0627\u0644\u0645\u0648\u0638\u0651\u0641'),
                        items: employees.map((e) => DropdownMenuItem<int>(value: e['id'] as int, child: Text(e['full_name'].toString()))).toList(),
                        onChanged: (v) => setState(() => _employeeId = v),
                      ),
                    if (_custodianType == 'department')
                      DropdownButtonFormField<String>(
                        initialValue: _department,
                        decoration: const InputDecoration(labelText: '\u0627\u0644\u0642\u0633\u0645'),
                        items: departments.map((d) => DropdownMenuItem<String>(value: d['name'].toString(), child: Text(d['name'].toString()))).toList(),
                        onChanged: (v) => setState(() => _department = v),
                      ),
                    const SizedBox(height: 16),
                    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                    ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting ? const CircularProgressIndicator() : const Text('\u062a\u0633\u0644\u064a\u0645 \u0639\u0647\u062f\u0629'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }
}
