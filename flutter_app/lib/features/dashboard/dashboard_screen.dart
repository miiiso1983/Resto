import '../../core/theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/offline_banner.dart';
import '../../shared/utils/formatters.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;
  String? _offlineNotice;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/dashboard', 'dashboard');
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _data = (body['data'] as Map).cast<String, dynamic>();
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل بيانات لوحة التحكم');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
              child: _data == null
                  ? const SizedBox()
                  : _buildKpiGrid(context),
            ),
          ),
        ],
      ),
    );
  }

  /// يبني بطاقات المؤشرات فقط لما يُرجعه الخادم من مفاتيح (الخادم يستبعد ما لا يملك
  /// المستخدم صلاحية الاطلاع عليه)، وإلا يظهر رسالة عند عدم توفر أي مؤشر.
  Widget _buildKpiGrid(BuildContext context) {
    final data = _data!;
    final cards = <Widget>[
      if (data.containsKey('today_orders'))
        KpiCard(label: 'طلبات اليوم', value: Formatters.number(data['today_orders']),
            icon: Icons.receipt_long, color: AppTheme.brandDark),
      if (data.containsKey('today_sales'))
        KpiCard(label: 'مبيعات اليوم', value: Formatters.currency(data['today_sales']),
            icon: Icons.attach_money, color: AppTheme.brand),
      if (data.containsKey('cash_balance'))
        KpiCard(label: 'رصيد الصندوق', value: Formatters.currency(data['cash_balance']),
            icon: Icons.account_balance_wallet, color: Colors.teal),
      if (data.containsKey('low_stock_items'))
        KpiCard(label: 'نواقص المخزون', value: Formatters.number(data['low_stock_items']),
            icon: Icons.warning_amber, color: Colors.orange),
      if (data.containsKey('pending_approvals'))
        KpiCard(label: 'موافقات معلّقة', value: Formatters.number(data['pending_approvals']),
            icon: Icons.fact_check, color: AppTheme.brand),
    ];

    if (cards.isEmpty) {
      return const Center(child: Text('لا توجد مؤشرات متاحة لصلاحياتك'));
    }

    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
      childAspectRatio: 1.5,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: cards,
    );
  }
}
