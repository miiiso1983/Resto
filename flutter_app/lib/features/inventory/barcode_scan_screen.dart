import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/barcode_scanner.dart';
import '../../shared/widgets/offline_banner.dart';

class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  final _codeCtrl = TextEditingController();
  Map<String, dynamic>? _item;
  bool _loading = false;
  String? _error;
  String? _offlineNotice;

  Future<void> _lookup(String code) async {
    setState(() { _loading = true; _error = null; _item = null; _offlineNotice = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/inventory/barcode', 'inventory_barcode_$code', query: {'code': code});
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        setState(() {
          _item = body['data'] as Map<String, dynamic>?;
          _offlineNotice = res.fromCache ? res.errorMessage : null;
        });
      } else {
        setState(() => _error = body['error']?.toString() ?? 'صنف غير موجود');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذّر البحث عن الباركود');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _go(String path) => context.push(path, extra: _item);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح الباركود')),
      body: Column(
        children: [
          OfflineBanner(message: _offlineNotice),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    decoration: const InputDecoration(labelText: 'أو أدخل الباركود يدوياً'),
                    keyboardType: TextInputType.text,
                  ),
                ),
                BarcodeScanButton(onCode: (code) { _codeCtrl.text = code; _lookup(code); }),
                IconButton(icon: const Icon(Icons.search), onPressed: () => _lookup(_codeCtrl.text.trim())),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            ),
          Expanded(child: _item == null ? const Center(child: Text('امسح باركود لعرض تفاصيل الصنف')) : _buildDetails()),
        ],
      ),
    );
  }

  Widget _buildDetails() {
    final it = _item!;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(it['name']?.toString() ?? '', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('النوع: ${it['category_type'] ?? ''}'),
                Text('الوحدة: ${it['unit_name'] ?? ''}'),
                Text('المخزون: ${it['warehouse_balance'] ?? 0}'),
                Text('إجمالي: ${it['total_balance'] ?? 0}'),
                Text('الباركود: ${it['barcode'] ?? ''}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            ElevatedButton.icon(onPressed: () => _go('/inventory/entry'), icon: const Icon(Icons.arrow_downward), label: const Text('إدخال')),
            ElevatedButton.icon(onPressed: () => _go('/inventory/exit'), icon: const Icon(Icons.arrow_upward), label: const Text('إخراج')),
            ElevatedButton.icon(onPressed: () => _go('/inventory/transfer'), icon: const Icon(Icons.swap_horiz), label: const Text('تحويل')),
            ElevatedButton.icon(onPressed: () => _go('/custody/issue'), icon: const Icon(Icons.handshake), label: const Text('تسليم عهدة')),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }
}
