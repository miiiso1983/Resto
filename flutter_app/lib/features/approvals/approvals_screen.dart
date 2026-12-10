import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../../core/data/cached_repository.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/auth_provider.dart';
import '../../shared/widgets/offline_banner.dart';
import 'workflow_details_screen.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _myRequests = [];
  List<dynamic> _pending = [];

  static const _statusLabels = {
    'draft': 'مسوّدة',
    'pending': 'معلق',
    'approved': 'معتمد',
    'rejected': 'مرفوض',
    'returned_for_edit': 'يعيد تعديل',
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; _offlineNotice = null; });
    try {
      final repo = context.read<CachedRepository>();
      final myRes = await repo.getJson('/workflows/my-requests', 'my_requests');
      final myBody = myRes.data as Map<String, dynamic>;
      final pendingRes = await repo.getJson('/workflows/pending', 'pending_approvals');
      final pendingBody = pendingRes.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _myRequests = (myBody['data'] as List?) ?? [];
        _pending = (pendingBody['data'] as List?) ?? [];
        _offlineNotice = myRes.fromCache ? myRes.errorMessage : (pendingRes.fromCache ? pendingRes.errorMessage : null);
      });
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر تحميل الموافقات';
      if (e is DioException && e.response?.data is Map) {
        message = (e.response!.data as Map)['error']?.toString() ?? message;
      } else if (e is DioException) {
        message = 'تعذر الاتصال بالخادم (${e.type})';
      }
      setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(int id, String decision) async {
    final api = context.read<ApiClient>();
    try {
      await api.post('/workflows/requests/$id/decide', data: {'decision': decision});
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال القرار، تحقق من الاتصال')),
        );
      }
    }
  }

  Future<void> _openDetails(int id) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => WorkflowDetailsScreen(requestId: id)),
    );
    if (changed == true) _load();
  }

  Future<void> _cancel(int id) async {
    final api = context.read<ApiClient>();
    try {
      await api.post('/workflows/requests/$id/cancel');
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إلغاء الطلب')),
        );
      }
    }
  }

  Widget _buildStatusChip(String status) {
    final label = _statusLabels[status] ?? status;
    final color = _statusColors[status] ?? Colors.blueGrey;
    return Chip(
      label: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _buildMyRequestsList() {
    if (_myRequests.isEmpty) {
      return const Center(child: Text('لا توجد طلبات مرسلة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _myRequests.length,
      itemBuilder: (context, i) {
        final r = _myRequests[i] as Map;
        final status = r['status']?.toString() ?? 'pending';
        final canEdit = status == 'returned_for_edit' || status == 'draft' || status == 'pending';
        final canCancel = status == 'draft' || status == 'pending' || status == 'returned_for_edit';
        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: _buildStatusChip(status),
                title: Text(r['template_name']?.toString() ?? r['title']?.toString() ?? 'طلب موافقة'),
                subtitle: Text('رقم: ${r['request_no']?.toString() ?? '#${r['id']}'} — المبلغ: ${r['amount'] ?? 0}'),
              ),
              if (r['return_notes']?.toString().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'ملاحظة المدير: ${r['return_notes']}',
                    style: TextStyle(color: Colors.deepPurple[700], fontSize: 13),
                  ),
                ),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                children: [
                  if (canEdit)
                    TextButton.icon(
                      icon: const Icon(Icons.edit, color: Colors.deepPurple),
                      label: const Text('تعديل', style: TextStyle(color: Colors.deepPurple)),
                      onPressed: () => context.go('/approvals/edit/${r['id']}'),
                    ),
                  if (canCancel)
                    TextButton.icon(
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('إلغاء', style: TextStyle(color: Colors.red)),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('إلغاء الطلب'),
                            content: const Text('هل أنت متأكد من إلغاء هذا الطلب؟'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('تراجع')),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('إلغاء', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) _cancel(r['id'] as int);
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPendingList() {
    if (_pending.isEmpty) {
      return const Center(child: Text('لا توجد طلبات موافقة معلّقة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _pending.length,
      itemBuilder: (context, i) {
        final r = _pending[i] as Map;
        final stepTitle = r['step']?['title']?.toString() ?? r['step_title']?.toString() ?? '';
        return Card(
          child: ListTile(
            title: Text(r['template_name']?.toString() ?? r['title']?.toString() ?? 'طلب موافقة'),
            subtitle: Text('من: ${r['requester_name']?.toString() ?? r['requester']?.toString() ?? ''}${stepTitle.isNotEmpty ? ' — الخطوة: $stepTitle' : ''}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check_circle, color: Colors.green),
                  onPressed: () => _decide(r['id'] as int, 'approved'),
                ),
                IconButton(
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  onPressed: () => _decide(r['id'] as int, 'rejected'),
                ),
                if (r['can_return'] == true || r['step']?['can_return_for_edit'] == true)
                  IconButton(
                    icon: const Icon(Icons.edit_note, color: Colors.deepPurple),
                    onPressed: () => _decide(r['id'] as int, 'returned_for_edit'),
                  ),
              ],
            ),
            onTap: () => _openDetails(r['id'] as int),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canCreate = auth.can('mobile.approvals') ||
        auth.can('workflow.create') ||
        auth.can('hr.overtime.request') ||
        auth.can('hr.overtime.approve') ||
        auth.can('approvals.decide') ||
        auth.can('hr.manage') ||
        auth.isManagerOrHigher;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الموافقات'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'طلباتي', icon: Icon(Icons.folder_shared_outlined)),
            Tab(text: 'معلق', icon: Icon(Icons.pending_actions_outlined)),
          ],
        ),
      ),
      body: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          if (canCreate)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: ElevatedButton.icon(
                onPressed: () => context.go('/approvals/create'),
                icon: const Icon(Icons.add),
                label: const Text('إنشاء طلب موافقة'),
              ),
            ),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              onRetry: _load,
              child: TabBarView(
                controller: _tabController,
                children: [
                  RefreshIndicator(onRefresh: _load, child: _buildMyRequestsList()),
                  RefreshIndicator(onRefresh: _load, child: _buildPendingList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
