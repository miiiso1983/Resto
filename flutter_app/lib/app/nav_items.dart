import 'package:flutter/material.dart';

class NavItem {
  const NavItem({required this.path, required this.label, required this.icon, this.permissions = const []});
  final String path;
  final String label;
  final IconData icon;

  /// الصلاحيات التي تمنح إمكانية الوصول لهذا العنصر (يكفي امتلاك واحدة منها).
  /// قائمة فارغة تعني أن العنصر متاح لكل مستخدم مسجّل دخول (بدون شرط صلاحية).
  final List<String> permissions;
}

/// عناصر التنقل الرئيسية للتطبيق (تُستخدم في الـ Drawer/BottomNav/NavigationRail)
/// تُفلتر هذه القائمة بحسب صلاحيات المستخدم قبل عرضها (انظر AppShell/AuthProvider.can).
const List<NavItem> kNavItems = [
  NavItem(path: '/dashboard', label: 'الرئيسية', icon: Icons.dashboard_outlined),
  NavItem(path: '/notifications', label: 'الإشعارات', icon: Icons.notifications_outlined),
  NavItem(path: '/approvals', label: 'الموافقات', icon: Icons.fact_check_outlined, permissions: ['approvals.decide', 'mobile.approvals', 'workflow.decide', 'workflow.create', 'hr.overtime.request', 'hr.overtime.approve', 'hr.manage']),
  NavItem(path: '/sales', label: 'المبيعات', icon: Icons.point_of_sale_outlined, permissions: ['sales.view', 'sales.create', 'pos.use']),
  NavItem(path: '/kitchen', label: 'المطبخ', icon: Icons.soup_kitchen_outlined, permissions: ['kitchen.view', 'kitchen.manage']),
  NavItem(path: '/inventory', label: 'المخزون', icon: Icons.inventory_2_outlined, permissions: ['inventory.view', 'inventory.manage', 'inventory.mobile']),
  NavItem(path: '/purchasing', label: 'المشتريات', icon: Icons.shopping_cart_outlined, permissions: ['purchasing.view', 'purchasing.manage', 'mobile.requests', 'material_request.mobile']),
  NavItem(path: '/hr', label: 'الموارد البشرية', icon: Icons.badge_outlined, permissions: ['attendance.self', 'mobile.attendance', 'hr.view', 'hr.clock']),
  NavItem(path: '/clock', label: 'بصمة الحضور', icon: Icons.fingerprint_outlined, permissions: ['attendance.self', 'mobile.attendance', 'hr.view', 'hr.clock']),
  NavItem(path: '/call-center', label: 'كول سنتر', icon: Icons.phone_in_talk_outlined, permissions: ['reservations.manage', 'reservations.view', 'call_center.manage', 'reception.manage']),
  NavItem(path: '/ptt', label: 'PTT', icon: Icons.mic_outlined, permissions: ['ptt.use', 'ptt.view', 'ptt.manage']),
  NavItem(path: '/reservations', label: 'الحجوزات', icon: Icons.event_seat_outlined, permissions: ['reservations.manage', 'reservations.view', 'call_center.manage', 'reception.manage']),
  NavItem(path: '/tasks', label: 'المهام', icon: Icons.task_alt_outlined, permissions: ['tasks.self', 'mobile.tasks']),
  NavItem(path: '/assets', label: 'العهدة والأصول', icon: Icons.inventory_outlined, permissions: ['custody.manage', 'custody.mobile', 'hr.custody.view']),
  NavItem(path: '/reports', label: 'التقارير', icon: Icons.bar_chart_outlined, permissions: ['reports.view', 'hr.reports.view', 'accounting.reports']),
];

/// عناصر القائمة السفلية (Bottom Navigation) — 5 عناصر فقط
const List<NavItem> kBottomNavItems = [
  NavItem(path: '/dashboard', label: 'الرئيسية', icon: Icons.dashboard_outlined),
  NavItem(path: '/approvals', label: 'الموافقات وإنشاء طلب', icon: Icons.fact_check_outlined, permissions: ['approvals.decide', 'mobile.approvals', 'workflow.decide', 'workflow.create', 'hr.overtime.request', 'hr.overtime.approve', 'hr.manage']),
  NavItem(path: '/notifications', label: 'الإشعارات', icon: Icons.notifications_outlined),
  NavItem(path: '/clock', label: 'البصمة', icon: Icons.fingerprint_outlined, permissions: ['attendance.self', 'mobile.attendance', 'hr.view', 'hr.clock']),
  NavItem(path: '/ptt', label: 'PTT', icon: Icons.mic_outlined, permissions: ['ptt.use', 'ptt.view', 'ptt.manage']),
];
