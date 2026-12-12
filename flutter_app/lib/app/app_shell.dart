import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../features/auth/auth_provider.dart';
import '../shared/widgets/resto_mark.dart';
import 'nav_items.dart';

/// هيكل تنقل متجاوب: NavigationRail للشاشات الكبيرة (تابلت/سطح مكتب)
/// وDrawer + BottomNavigationBar (لأهم 5 عناصر) للهاتف
/// يفلتر عناصر التنقل حسب صلاحيات المستخدم الحالي (عنصر بلا شرط صلاحية يظهر دائماً)
List<NavItem> _visibleNavItems(AuthProvider auth) {
  return kNavItems
      .where((e) => e.permissions.isEmpty || e.permissions.any(auth.can))
      .toList();
}

List<NavItem> _visibleBottomNavItems(AuthProvider auth) {
  return kBottomNavItems
      .where((e) => e.permissions.isEmpty || e.permissions.any(auth.can))
      .toList();
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  int _selectedIndex(List<NavItem> items) {
    final idx = items.indexWhere((e) => location.startsWith(e.path));
    return idx == -1 ? 0 : idx;
  }

  void _onSelect(BuildContext context, List<NavItem> items, int index) {
    context.go(items[index].path);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final allItems = _visibleNavItems(auth);
    final bottomItems = _visibleBottomNavItems(auth);
    final isWide =
        MediaQuery.sizeOf(context).width >= AppConfig.tabletBreakpoint;
    final selectedIndex = _selectedIndex(allItems);
    final bottomSelectedIndex = _selectedIndex(bottomItems);
    final title = allItems.isEmpty ? '' : allItems[selectedIndex].label;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: (i) =>
                            _onSelect(context, allItems, i),
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _NavigationMark(
                            organizationLogo:
                                auth.organization?['logo'] as String?,
                          ),
                        ),
                        destinations: allItems
                            .map(
                              (e) => NavigationRailDestination(
                                icon: Icon(e.icon),
                                label: Text(e.label),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  _TopBar(title: title),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: _AppDrawer(
        items: allItems,
        selectedIndex: selectedIndex,
        onSelect: (i) {
          Navigator.pop(context);
          _onSelect(context, allItems, i);
        },
      ),
      body: child,
      bottomNavigationBar: bottomItems.isEmpty
          ? null
          : NavigationBar(
              selectedIndex: bottomSelectedIndex.clamp(
                0,
                bottomItems.length - 1,
              ),
              onDestinationSelected: (i) => _onSelect(context, bottomItems, i),
              destinations: bottomItems
                  .map(
                    (e) => NavigationDestination(
                      icon: Icon(e.icon),
                      label: e.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          Text(
            auth.user?['name']?.toString() ?? '',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          ),
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });
  final List<NavItem> items;
  final int selectedIndex;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Drawer(
      backgroundColor: Theme.of(context).drawerTheme.backgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  _NavigationMark(
                    organizationLogo: auth.organization?['logo'] as String?,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      auth.organization?['name']?.toString() ??
                          AppConfig.appName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white24),
            Expanded(
              child: ListView(
                children: List.generate(items.length, (i) {
                  final item = items[i];
                  final selected = i == selectedIndex;
                  return ListTile(
                    leading: Icon(
                      item.icon,
                      color: selected ? AppTheme.copper : Colors.white,
                    ),
                    title: Text(
                      item.label,
                      style: const TextStyle(color: Colors.white),
                    ),
                    selected: selected,
                    selectedTileColor: AppTheme.sidebarHover,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onTap: () => onSelect(i),
                  );
                }),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white),
              title: const Text(
                'تسجيل الخروج',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => auth.logout(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationMark extends StatelessWidget {
  const _NavigationMark({this.organizationLogo});

  final String? organizationLogo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.ivory,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: RestoMark(size: 36, organizationLogo: organizationLogo),
      ),
    );
  }
}
