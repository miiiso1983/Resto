import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/offline_banner.dart';

class InventoryReportsScreen extends StatefulWidget {
  const InventoryReportsScreen({super.key});

  @override
  State<InventoryReportsScreen> createState() => _InventoryReportsScreenState();
}

class _InventoryReportsScreenState extends State<InventoryReportsScreen> {
  String _type = 'all';
  bool _loading = false;
  List<Map<String, dynamic>> _rows = [];
  String? _error;
  String? _offlineNotice;

  final _types = ['all', 'raw', 'asset', 'tool', 'clothing', 'prepared'];

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; _offlineNotice = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/reports/inventory', 'reports_inventory_$_type', query: {'type': _type});
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        setState(() {
          _rows = ((body['data'] as List?) ?? []).map((e) => e as Map<String, dynamic>).toList();
          _offlineNotice = res.fromCache ? res.errorMessage : null;
        });
      } else {
        setState(() => _error = body['error']?.toString() ?? '\u0641\u0634\u0644 \u062a\u062d\u0645\u064a\u0644 \u0627\u0644\u062a\u0642\u0631\u064a\u0631');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '\u062a\u0639\u0630\u0651\u0631 \u062a\u062d\u0645\u064a\u0644 \u0627\u0644\u062a\u0642\u0631\u064a\u0631');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('\u062a\u0642\u0631\u064a\u0631 \u0627\u0644\u0645\u062e\u0632\u0648\u0646')),
      body: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: '\u0646\u0648\u0639 \u0627\u0644\u0635\u0646\u0641'),
                    items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() => _type = v ?? 'all'),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: _loading ? null : _load, child: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('\u0639\u0631\u0636')),
              ],
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          Expanded(
            child: _rows.isEmpty
                ? const Center(child: Text('\u0644\u0627 \u064a\u0648\u062c\u062f \u0628\u064a\u0627\u0646\u0627\u062a'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rows.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = _rows[i];
                      final count = int.tryParse('${r['items_count']}') ?? 0;
                      final qty = double.tryParse('${r['total_qty']}') ?? 0;
                      final value = double.tryParse('${r['total_value']}') ?? 0;
                      return ListTile(
                        title: Text(r['category_type']?.toString() ?? ''),
                        subtitle: Text('\u0627\u0644\u0623\u0635\u0646\u0627\u0641: $count \u2022 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0643\u0645\u064a\u0629: $qty'),
                        trailing: Text(value.toStringAsFixed(2)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
