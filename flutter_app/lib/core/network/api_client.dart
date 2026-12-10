import 'package:dio/dio.dart';
import '../config.dart';
import '../storage/auth_storage.dart';

/// عميل REST موحّد يتصل بخادم Resto (PHP MVC)
class ApiClient {
  ApiClient({AuthStorage? authStorage}) : _authStorage = authStorage ?? AuthStorage() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {'Accept': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = options.extra.containsKey('sessionToken')
            ? options.extra['sessionToken'] as String?
            : await currentToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final token = await currentToken();
        if (error.response?.statusCode == 401 && token != null &&
            error.requestOptions.headers['Authorization'] == 'Bearer $token') {
          onUnauthorized?.call();
        }
        handler.next(error);
      },
    ));
  }

  final AuthStorage _authStorage;
  late final Dio _dio;

  /// يُستدعى عند انتهاء صلاحية الجلسة (401) لإعادة التوجيه لتسجيل الدخول
  void Function()? onUnauthorized;

  Future<String?> currentToken() => _authStorage.getToken();

  Future<Response> get(String path, {Map<String, dynamic>? query, Options? options}) {
    return _dio.get(path, queryParameters: query, options: options);
  }

  Future<List<int>> attachmentBytes(String path) async {
    if (!path.startsWith('/uploads/')) throw ArgumentError('Invalid attachment path');
    final response = await _dio.getUri<List<int>>(
      Uri.parse(AppConfig.baseUrl).resolve(path),
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  }

  Future<Response> post(String path, {dynamic data, Options? options}) {
    return _dio.post(path, data: data, options: options);
  }

  /// تنفيذ طلب عام (يُستخدم في إعادة تشغيل طابور المزامنة أوف لاين)
  Future<Response> request(String method, String path, {dynamic data, required String token}) {
    return _dio.request(path, data: data, options: Options(method: method, extra: {'sessionToken': token}));
  }

  static bool isNetworkError(Object error) {
    if (error is DioException) {
      return error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout;
    }
    return false;
  }
}
