import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/config.dart';
import '../auth/auth_provider.dart';
import '../../core/data/cached_repository.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

class MaintenanceDetailScreen extends StatefulWidget {
  const MaintenanceDetailScreen({super.key, required this.id});
  final int id;

  @override
  State<MaintenanceDetailScreen> createState() => _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState extends State<MaintenanceDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _row;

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
      final res = await repo.getJson('/api/maintenance/${widget.id}', 'maintenance_${widget.id}');
      if (!mounted) return;
      final data = res.data as Map<String, dynamic>;
      setState(() => _row = data['data'] as Map<String, dynamic>?);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل تفاصيل الطلب');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _transition(String action) async {
    final repo = context.read<CachedRepository>();
    final res = await repo.postOrQueue('/api/maintenance/${widget.id}/$action', {}, entity: 'maintenance');
    if (mounted && res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.errorMessage!)));
    }
    _load();
  }

  Future<void> _assign() async {
    final employees = await _fetchMaintenanceEmployees();
    if (!mounted) return;
    if (employees.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يوجد موظفون في قسم الصيانة')));
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: employees.length,
            itemBuilder: (context, i) {
              final e = employees[i];
              return ListTile(
                title: Text(e['full_name']?.toString() ?? '—'),
                subtitle: Text(e['emp_code']?.toString() ?? '—'),
                onTap: () async {
                  final scaffold = ScaffoldMessenger.of(context);
                  final repo = context.read<CachedRepository>();
                  Navigator.pop(context);
                  final res = await repo.postOrQueue('/api/maintenance/${widget.id}/assign', {'assigned_to': e['id']}, entity: 'maintenance');
                  if (mounted && res.errorMessage != null) {
                    scaffold.showSnackBar(SnackBar(content: Text(res.errorMessage!)));
                  }
                  _load();
                },
              );
            },
          ),
        );
      },
    );
  }

  Future<List<dynamic>> _fetchMaintenanceEmployees() async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/api/maintenance/employees');
      final body = res.data as Map<String, dynamic>;
      return (body['data'] as List?) ?? [];
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل طلب الصيانة')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: AsyncStateView(
          loading: _loading,
          error: _error,
          onRetry: _load,
          child: _row == null
              ? const SizedBox.shrink()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfo('الرقم', _row!['request_number']?.toString() ?? '—'),
                      _buildInfo('العطل', _row!['title']?.toString() ?? '—'),
                      _buildInfo('الجهاز', _row!['device_name']?.toString() ?? '—'),
                      _buildInfo('الحالة', null, chip: _row!['status']?.toString() ?? 'pending'),
                      _buildInfo('صاحب الطلب', _row!['requester_name']?.toString() ?? '—'),
                      _buildInfo('المعين', _row!['assigned_name']?.toString() ?? '—'),
                      if (_row!['description'] != null && _row!['description'].toString().isNotEmpty)
                        _buildInfo('ملاحظات', _row!['description']?.toString() ?? '—'),
                      if (_row!['image_path'] != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              '${AppConfig.baseUrl}${_row!['image_path']}',
                              headers: context.read<AuthProvider>().attachmentHeaders,
                              height: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => const Text('تعذر تحميل الصورة'),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      _buildActions(),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildInfo(String label, String? value, {String? chip}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: chip != null
                ? Chip(
                    label: Text(_statusLabels[chip] ?? chip),
                    backgroundColor: (_statusColors[chip] ?? Colors.grey).withValues(alpha: 0.15),
                    labelStyle: TextStyle(color: _statusColors[chip] ?? Colors.grey),
                  )
                : Text(value ?? '—'),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    final status = _row!['status']?.toString() ?? 'pending';
    final isManager = _row!['is_maintenance_manager'] == true;
    final isAssignedToMe = _row!['is_assigned_to_me'] == true;
    final isRequester = _row!['is_requester'] == true;
    final children = <Widget>[];

    if (isManager && status == 'pending') {
      children.add(ElevatedButton.icon(
        onPressed: _assign,
        icon: const Icon(Icons.person_add),
        label: const Text('تعيين موظف'),
      ));
    }
    if (isAssignedToMe && status == 'assigned') {
      children.add(ElevatedButton.icon(
        onPressed: () => _transition('start'),
        icon: const Icon(Icons.play_arrow),
        label: const Text('الموافقة وبدء المهمة'),
      ));
    }
    if (isAssignedToMe && status == 'in_progress') {
      children.add(ElevatedButton.icon(
        onPressed: () => _transition('finish'),
        icon: const Icon(Icons.check),
        label: const Text('إنهاء المهمة'),
      ));
    }
    if (isRequester && status == 'completed') {
      children.add(ElevatedButton.icon(
        onPressed: () => _transition('confirm'),
        icon: const Icon(Icons.thumb_up),
        label: const Text('تأكيد إنجاز العمل'),
      ));
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 12, runSpacing: 12, children: children);
  }
}
