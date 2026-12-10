import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';

class MaintenanceCreateScreen extends StatefulWidget {
  const MaintenanceCreateScreen({super.key});

  @override
  State<MaintenanceCreateScreen> createState() => _MaintenanceCreateScreenState();
}

class _MaintenanceCreateScreenState extends State<MaintenanceCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _deviceController = TextEditingController();
  final _descriptionController = TextEditingController();
  File? _photo;
  bool _submitting = false;

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (!mounted) return;
    if (file != null) setState(() => _photo = File(file.path));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يجب إرفاق صورة من الكاميرا')));
      return;
    }
    setState(() => _submitting = true);
    final api = context.read<ApiClient>();
    try {
      final bytes = await _photo!.readAsBytes();
      final ext = _photo!.path.contains('.') ? _photo!.path.split('.').last.toLowerCase() : 'jpg';
      final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
      final base64 = 'data:$mime;base64,${base64Encode(bytes)}';
      final res = await api.post('/api/maintenance', data: {
        'title': _titleController.text.trim(),
        'device_name': _deviceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'image_base64': base64,
      });
      final body = res.data as Map<String, dynamic>;
      if (!mounted) return;
      if (body['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم إرسال طلب الصيانة: ${body['request_number'] ?? body['id']}')),
        );
        context.go('/maintenance');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(body['error']?.toString() ?? 'فشل إرسال الطلب')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      String message = 'تعذر إرسال الطلب، تحقق من الاتصال';
      if (e is Exception) {
        final msg = e.toString();
        if (msg.contains('error')) message = msg;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب صيانة جديد')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'اسم العطل *'),
                validator: (v) => v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deviceController,
                decoration: const InputDecoration(labelText: 'اسم الجهاز *'),
                validator: (v) => v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'ملاحظات إضافية'),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              Text('صورة العطل *', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              if (_photo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_photo!, height: 200, fit: BoxFit.cover),
                ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: Text(_photo == null ? 'التقاط صورة من الكاميرا' : 'إعادة التقاط الصورة'),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
                  label: Text(_submitting ? 'جاري الإرسال...' : 'إرسال الطلب'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
