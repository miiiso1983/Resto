import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/offline_banner.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/notifications', 'notifications');
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _items = (body['data'] as List?) ?? [];
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل الإشعارات');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(int id) async {
    final api = context.read<ApiClient>();
    try {
      await api.post('/notifications/$id/read');
    } catch (_) {}
  }

  void _showDetail(Map<String, dynamic> n) async {
    final id = n['id'] as int?;
    if (id != null && (n['is_read'] ?? 0) == 0) {
      await _markRead(id);
      setState(() => n['is_read'] = 1);
    }
    if (!mounted) return;
    final metadata = n['metadata_json'] is String && (n['metadata_json'] as String).isNotEmpty
        ? (jsonDecode(n['metadata_json'] as String) as Map<String, dynamic>?)
        : (n['metadata_json'] as Map<String, dynamic>?);
    final entityType = n['entity_type']?.toString();
    final entityId = n['entity_id'];
    final link = n['link']?.toString();
    final actionType = n['action_type']?.toString();
    final createdAt = n['created_at']?.toString() ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              actionType == 'pending_approval' || actionType == 'pending_reminder' || actionType == 'pending_reminder_manager'
                  ? Icons.pending_actions
                  : actionType == 'approved'
                      ? Icons.check_circle
                      : actionType == 'rejected'
                          ? Icons.cancel
                          : actionType == 'returned_for_edit'
                              ? Icons.edit_note
                              : Icons.notifications,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(n['title']?.toString() ?? 'تفاصيل الإشعار')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(n['body']?.toString() ?? '', style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 16),
              if (metadata != null) ...[
                const Divider(),
                if (metadata['template_name'] != null) _detailRow('نوع الطلب', metadata['template_name'].toString()),
                if (metadata['request_no'] != null) _detailRow('رقم الطلب', metadata['request_no'].toString()),
                if (metadata['requester_name'] != null) _detailRow('الطالب', metadata['requester_name'].toString()),
                if (metadata['hours_pending'] != null) _detailRow('مدة الانتظار', '${metadata['hours_pending']} ساعة'),
                if (metadata['status'] != null) _detailRow('الحالة', metadata['status'].toString()),
                if (metadata['step_title'] != null) _detailRow('الخطوة', metadata['step_title'].toString()),
              ],
              const Divider(),
              _detailRow('التاريخ', createdAt),
              if (actionType != null) _detailRow('نوع الإشعار', _actionTypeLabel(actionType)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إغلاق'),
          ),
          if (link != null && link.isNotEmpty && entityType == 'request' && entityId != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/approvals');
              },
              child: const Text('فتح الطلب'),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _actionTypeLabel(String actionType) {
    return {
      'pending_approval': 'طلب موافقة',
      'pending_reminder': 'تذكير طلب معلق',
      'pending_reminder_manager': 'تذكير مدير مباشر',
      'approved': 'موافقة',
      'rejected': 'رفض',
      'returned_for_edit': 'طلب تعديل',
      'escalated': 'تصعيد',
      'status_update': 'تحديث حالة',
    }[actionType] ?? actionType;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              error: _error,
              onRetry: _load,
              child: _items.isEmpty
                  ? const Center(child: Text('لا توجد إشعارات'))
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (a, b) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final n = _items[i] as Map;
                        final read = (n['is_read'] ?? 0) == 1;
                        return ListTile(
                          leading: Icon(Icons.notifications,
                              color: read ? Colors.grey : Theme.of(context).colorScheme.primary),
                          title: Text(n['title']?.toString() ?? '', style: TextStyle(fontWeight: read ? FontWeight.normal : FontWeight.bold)),
                          subtitle: Text(n['body']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: Text(n['created_at']?.toString().split(' ').first ?? '',
                              style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          onTap: () => _showDetail(n.cast<String, dynamic>()),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
