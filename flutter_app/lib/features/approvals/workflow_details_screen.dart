import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

/// شاشة تفاصيل طلب الموافقة (Workflow Request)
/// تعرض بيانات الطلب وحقوله وسجل الإجراءات، مع حقل ملاحظات
/// وأزرار: موافقة / رفض / إعادة للتعديل (لمن يملك صلاحية القرار).
class WorkflowDetailsScreen extends StatefulWidget {
  final int requestId;
  const WorkflowDetailsScreen({super.key, required this.requestId});

  @override
  State<WorkflowDetailsScreen> createState() => _WorkflowDetailsScreenState();
}

class _WorkflowDetailsScreenState extends State<WorkflowDetailsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _request;
  List<dynamic> _history = [];
  bool _canDecide = false;
  bool _submitting = false;
  final _notesController = TextEditingController();

  static const _statusLabels = {
    'draft': 'مسوّدة',
    'pending': 'معلق',
    'approved': 'معتمد',
    'rejected': 'مرفوض',
    'returned_for_edit': 'معاد للتعديل',
    'cancelled': 'ملغى',
  };

  static const _statusColors = {
    'draft': Colors.grey,
    'pending': Colors.orange,
    'approved': Colors.green,
    'rejected': Colors.red,
    'returned_for_edit': Colors.deepPurple,
    'cancelled': Colors.black54,
  };

  static const _actionLabels = {
    'submitted': 'إرسال',
    'approved': 'موافقة',
    'rejected': 'رفض',
    'returned_for_edit': 'إعادة للتعديل',
    'resubmitted': 'إعادة إرسال',
    'cancelled': 'إلغاء',
    'edited': 'تعديل',
    'commented': 'تعليق',
    'delegated': 'تفويض',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/workflows/requests/${widget.requestId}');
      final body = res.data as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _request = data['request'] as Map<String, dynamic>;
        _history = (data['history'] as List?) ?? [];
        _canDecide = data['can_decide'] == true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر تحميل تفاصيل الطلب';
      if (e is DioException && e.response?.data is Map) {
        message = (e.response!.data as Map)['error']?.toString() ?? message;
      }
      setState(() { _error = message; _loading = false; });
    }
  }

  Future<void> _decide(String decision) async {
    final notes = _notesController.text.trim();
    if ((decision == 'rejected' || decision == 'returned_for_edit') && notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(decision == 'rejected' ? 'يرجى كتابة سبب الرفض في الملاحظات' : 'يرجى كتابة تعليمات التعديل في الملاحظات')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      final res = await api.post('/workflows/requests/${widget.requestId}/decide', data: {
        'decision': decision,
        'notes': notes,
      });
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_decisionSuccessMessage(decision))),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['error']?.toString() ?? 'فشل تسجيل القرار')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر إرسال القرار، تحقق من الاتصال';
      if (e is DioException && e.response?.data is Map) {
        message = (e.response!.data as Map)['error']?.toString() ?? message;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _decisionSuccessMessage(String decision) {
    switch (decision) {
      case 'approved': return 'تمت الموافقة على الطلب';
      case 'rejected': return 'تم رفض الطلب';
      case 'returned_for_edit': return 'تمت إعادة الطلب للتعديل';
      default: return 'تم تسجيل القرار';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _request?['template_name']?.toString() ?? _request?['title']?.toString() ?? 'تفاصيل الطلب';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AsyncStateView(
        loading: _loading,
        error: _error,
        onRetry: _load,
        child: _request == null
            ? const SizedBox.shrink()
            : Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          _buildHeaderCard(),
                          const SizedBox(height: 12),
                          _buildFieldsCard(),
                          const SizedBox(height: 12),
                          _buildHistoryCard(),
                        ],
                      ),
                    ),
                  ),
                  if (_canDecide) ...[
                    _buildNotesField(),
                    _buildActions(),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    final r = _request!;
    final status = r['status']?.toString() ?? 'pending';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r['title']?.toString() ?? r['template_name']?.toString() ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Chip(
                  label: Text(
                    _statusLabels[status] ?? status,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: _statusColors[status] ?? Colors.blueGrey,
                ),
              ],
            ),
            const Divider(),
            _infoRow('رقم الطلب', r['request_no']?.toString() ?? '#${r['id']}'),
            _infoRow('مقدم الطلب', r['requester_name']?.toString() ?? ''),
            if (r['requester_job_title']?.toString().isNotEmpty == true)
              _infoRow('المسمى الوظيفي', r['requester_job_title'].toString()),
            if (r['requester_department']?.toString().isNotEmpty == true)
              _infoRow('القسم', r['requester_department'].toString()),
            if (r['requester_position']?.toString().isNotEmpty == true)
              _infoRow('المنصب', r['requester_position'].toString()),
            if (r['employee_name']?.toString().isNotEmpty == true)
              _infoRow('الموظف', r['employee_name'].toString()),
            if ((r['amount'] is num && (r['amount'] as num) > 0) ||
                (double.tryParse(r['amount']?.toString() ?? '') ?? 0) > 0)
              _infoRow('المبلغ', r['amount'].toString()),
            if (r['created_at']?.toString().isNotEmpty == true)
              _infoRow('تاريخ الإنشاء', r['created_at'].toString()),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  /// عرض حقول الطلب المخزنة في data وفق تعريف fields في القالب
  Widget _buildFieldsCard() {
    final r = _request!;
    final data = (r['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final fields = (r['fields'] as List?) ?? [];
    final rows = <Widget>[];
    final shownKeys = <String>{};
    for (final f in fields) {
      if (f is! Map) continue;
      final name = f['name']?.toString() ?? '';
      final label = f['label']?.toString() ?? name;
      final type = f['type']?.toString() ?? 'text';
      shownKeys.add(name);
      if (type == 'items_list') {
        final items = (data[name] as List?) ?? [];
        if (items.isNotEmpty) rows.add(_buildItemsTable(label, items));
        continue;
      }
      final value = data[name];
      if (value == null || value.toString().isEmpty) continue;
      if (type == 'file') {
        rows.add(_buildAttachmentRow(label, value.toString()));
      } else {
        rows.add(_infoRow(label, value.toString()));
      }
    }
    // أي قيم إضافية في data غير معرفة في القالب (مثل employee_name)
    for (final entry in data.entries) {
      if (shownKeys.contains(entry.key)) continue;
      if (entry.key.startsWith('_')) continue;
      final v = entry.value;
      if (v == null || v.toString().isEmpty) continue;
      rows.add(_infoRow(entry.key, v.toString()));
    }
    // بنود طلب الشراء المُثريّة من الخادم
    if (r['purchase_request_items'] is List && (r['purchase_request_items'] as List).isNotEmpty) {
      rows.add(_buildPurchaseItemsTable((r['purchase_request_items'] as List)));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('بيانات الطلب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Divider(),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _buildItemsTable(String label, List<dynamic> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 6),
        Table(
          columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(1), 2: FlexColumnWidth(2)},
          border: TableBorder.all(color: Colors.grey.shade300, width: 1),
          children: [
            TableRow(
              decoration: BoxDecoration(color: Colors.grey.shade100),
              children: const [
                Padding(padding: EdgeInsets.all(6), child: Text('الصنف', style: TextStyle(fontWeight: FontWeight.bold))),
                Padding(padding: EdgeInsets.all(6), child: Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold))),
                Padding(padding: EdgeInsets.all(6), child: Text('السبب', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
            ...items.map((it) {
              final m = it as Map;
              final itemName = m['item_name']?.toString() ?? m['name']?.toString() ?? '';
              final qty = m['qty']?.toString() ?? m['quantity']?.toString() ?? '';
              final reason = m['reason']?.toString() ?? '';
              return TableRow(
                children: [
                  Padding(padding: const EdgeInsets.all(6), child: Text(itemName)),
                  Padding(padding: const EdgeInsets.all(6), child: Text(qty)),
                  Padding(padding: const EdgeInsets.all(6), child: Text(reason)),
                ],
              );
            }),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildPurchaseItemsTable(List<dynamic> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('الأصناف المطلوبة', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 6),
        Table(
          columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(2), 2: FlexColumnWidth(2)},
          border: TableBorder.all(color: Colors.grey.shade300, width: 1),
          children: [
            TableRow(
              decoration: BoxDecoration(color: Colors.grey.shade100),
              children: const [
                Padding(padding: EdgeInsets.all(6), child: Text('الصنف', style: TextStyle(fontWeight: FontWeight.bold))),
                Padding(padding: EdgeInsets.all(6), child: Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold))),
                Padding(padding: EdgeInsets.all(6), child: Text('السبب', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
            ...items.map((it) {
              final m = it as Map;
              return TableRow(
                children: [
                  Padding(padding: const EdgeInsets.all(6), child: Text(m['item_name']?.toString() ?? m['new_item_name']?.toString() ?? '')),
                  Padding(padding: const EdgeInsets.all(6), child: Text(m['qty']?.toString() ?? '')),
                  Padding(padding: const EdgeInsets.all(6), child: Text(m['notes']?.toString() ?? '')),
                ],
              );
            }),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildAttachmentRow(String label, String value) {
    final isPath = value.isNotEmpty && !value.startsWith('data:');
    return _infoRow(label, isPath ? 'مرفق مرفوع' : 'مرفق');
  }

  Widget _buildHistoryCard() {
    if (_history.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('سجل الإجراءات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Divider(),
            ..._history.map((h) {
              final m = h as Map;
              final action = m['action']?.toString() ?? '';
              final actor = m['actor_real_name']?.toString() ?? m['actor_name']?.toString() ?? '';
              final notes = m['notes']?.toString() ?? '';
              final stepTitle = m['step_title']?.toString() ?? '';
              final at = m['created_at']?.toString() ?? '';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_actionLabels[action] ?? action}${actor.isNotEmpty ? ' — $actor' : ''}${stepTitle.isNotEmpty ? ' ($stepTitle)' : ''}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    if (notes.isNotEmpty)
                      Text(notes, style: TextStyle(fontSize: 13, color: Colors.grey[800])),
                    if (at.isNotEmpty)
                      Text(at, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: TextField(
        controller: _notesController,
        enabled: !_submitting,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'ملاحظات (سبب الرفض / تعليمات التعديل)',
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildActions() {
    final canReturn = _request?['can_return'] == true ||
        (_request?['step'] is Map && (_request!['step'] as Map)['can_return_for_edit'] == true);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : () => _decide('approved'),
                    icon: _submitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_circle),
                    label: const Text('موافقة'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : () => _decide('rejected'),
                    icon: const Icon(Icons.cancel),
                    label: const Text('رفض'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                  ),
                ),
              ],
            ),
            if (canReturn) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _submitting ? null : () => _decide('returned_for_edit'),
                icon: const Icon(Icons.edit_note, color: Colors.deepPurple),
                label: const Text('إعادة للتعديل', style: TextStyle(color: Colors.deepPurple)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
