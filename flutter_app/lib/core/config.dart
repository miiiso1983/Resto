/// إعدادات عامة للتطبيق
class AppConfig {
  AppConfig._();

  /// رابط الخادم الأساسي (Cloudways) - يمكن تغييره لاحقاً بسهولة
  static const String baseUrl = String.fromEnvironment('RESTO_BASE_URL', defaultValue: 'http://127.0.0.1:8186');

  static const String apiBaseUrl = '$baseUrl/api';

  static const String appName = 'Resto';

  // ألوان الهوية البصرية
  static const int brandDarkValue = 0xFF49233f;
  static const int brandValue = 0xFF763858;
  static const int sidebarValue = 0xFF49233f;
  static const int sidebarHoverValue = 0xFF763858;

  /// عرض الشاشة الذي يعتبر بعده الجهاز تابلت/سطح مكتب
  static const double tabletBreakpoint = 900;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
