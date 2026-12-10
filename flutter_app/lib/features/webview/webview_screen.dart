import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/config.dart';
import '../../core/storage/auth_storage.dart';

/// شاشة WebView مخصصة لفتح صفحات الويب داخل التطبيق مع تسجيل الدخول تلقائياً
/// باستخدام API token.
class WebViewScreen extends StatefulWidget {
  final String path;
  final String title;

  const WebViewScreen({
    super.key,
    required this.path,
    required this.title,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  WebViewController? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final token = await AuthStorage().getToken();
    if (token == null || token.isEmpty) {
      setState(() { _error = 'لم يتم تسجيل الدخول'; _loading = false; });
      return;
    }

    final url = Uri.parse('${AppConfig.baseUrl}/mobile/web-auth');
    final form = Uri(queryParameters: {'token': token, 'redirect': widget.path}).query;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
          onWebResourceError: (err) {
            setState(() {
              _error = err.description.isNotEmpty ? err.description : 'فشل تحميل الصفحة';
              _loading = false;
            });
          },
        ),
      )
      ..loadRequest(url, method: LoadRequestMethod.post, body: Uint8List.fromList(utf8.encode(form)));

    setState(() {
      _controller = controller;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _controller == null ? null : () => _controller!.reload(),
          ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error!,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            )
          : _controller == null
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    WebViewWidget(controller: _controller!),
                    if (_loading)
                      const Center(
                        child: CircularProgressIndicator(),
                      ),
                  ],
                ),
    );
  }
}
