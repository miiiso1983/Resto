import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/data/cached_repository.dart';
import '../../shared/widgets/offline_banner.dart';
import 'liveness_camera_screen.dart';

/// شاشة بصمة الحضور والانصراف native (بدون WebView)
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _loading = true;
  bool _checking = false;
  String? _error;
  String? _offlineNotice;
  Map<String, dynamic>? _status;
  File? _photo;
  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _loadStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestCameraOnFirstEntry());
  }

  /// طلب إذن الكاميرا فور الدخول لشاشة الحضور أول مرة حتى تظهر نافذة النظام
  /// ويظهر خيار الكاميرا لاحقاً في إعدادات التطبيق.
  Future<void> _requestCameraOnFirstEntry() async {
    try {
      final status = await Permission.camera.status;
      if (status.isDenied) await Permission.camera.request();
    } catch (_) {}
  }

  Future<void> _loadStatus() async {
    setState(() { _loading = true; _error = null; });
    try {
      final repo = context.read<CachedRepository>();
      final res = await repo.getJson('/attendance/status', 'attendance_status');
      if (!mounted) return;
      setState(() {
        _status = ((res.data as Map)['data'] as Map?)?.cast<String, dynamic>();
        _offlineNotice = res.fromCache ? res.errorMessage : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تحميل حالة الحضور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _takeSelfie() async {
    // تحقق من الحالة الحالية أولاً
    var status = await Permission.camera.status;

    if (status.isGranted) {
      // الإذن ممنوح مسبقاً — افتح الكاميرا مباشرة
      if (!mounted) return;
      final file = await Navigator.push<File>(
        context,
        MaterialPageRoute(builder: (_) => const LivenessCameraScreen()),
      );
      if (file != null && mounted) setState(() => _photo = file);
      return;
    }

    if (status.isPermanentlyDenied) {
      // المستخدم رفض الإذن بشكل دائم — وجّهه إلى إعدادات التطبيق
      if (mounted) {
        final open = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('إذن الكاميرا مطلوب'),
            content: const Text('تم رفض إذن الكاميرا سابقاً. هل تريد فتح إعدادات التطبيق لتفعيله؟'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('فتح الإعدادات')),
            ],
          ),
        );
        if (open == true) {
          await openAppSettings();
        }
      }
      return;
    }

    // اطلب الإذن (لم يُطلب بعد أو رُفض مؤقتاً)
    status = await Permission.camera.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('يجب السماح بالوصول للكاميرا'),
          backgroundColor: Colors.orange,
        ));
      }
      return;
    }
    if (!mounted) return;
    final file = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const LivenessCameraScreen()),
    );
    if (file != null && mounted) setState(() => _photo = file);
  }

  Future<void> _check(String type) async {
    setState(() => _checking = true);
    final repo = context.read<CachedRepository>();
    try {
      final verified = await _verifyIdentity();
      if (!verified) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يتم التحقق من الهوية')));
        return;
      }

      await _takeSelfie();
      if (_photo == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يجب التقاط صورة')));
        return;
      }
      final selfieBytes = await _photo!.readAsBytes();
      final selfieBase64 = base64Encode(selfieBytes);

      final bool faceRequired = (_status?['face_recognition_required'] == true);
      final bool hasReference = (_status?['has_reference_photo'] == true);
      if (faceRequired) {
        if (!hasReference) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('لا توجد صورة مرجعية. راجع المدير لرفع صورة وجهك.'),
              backgroundColor: Colors.orange,
            ));
          }
          return;
        }
        final verifyRes = await repo.postJson('/attendance/verify-face', {'selfie': selfieBase64});
        if (!mounted) return;
        if (verifyRes.data?['ok'] != true || verifyRes.data?['matched'] != true) {
          final similarity = verifyRes.data?['similarity'];
          final msg = similarity != null
              ? 'لا يوجد تطابق كافٍ (التشابه: $similarity%). حاول مرة أخرى.'
              : verifyRes.errorMessage ?? 'فشل التحقق من الوجه';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(msg),
            backgroundColor: Colors.red,
          ));
          return;
        }
      }

      Position? pos;
      try {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm != LocationPermission.denied && perm != LocationPermission.deniedForever) {
          pos = await Geolocator.getCurrentPosition();
        }
      } catch (_) {}

      if (!mounted) return;
      final payload = <String, dynamic>{
        'check_type': type,
        if (pos != null) 'latitude': pos.latitude,
        if (pos != null) 'longitude': pos.longitude,
        'photo': selfieBase64,
      };

      final res = await repo.postJson('/attendance/check', payload);

      if (!mounted) return;
      if (res.data?['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res.data?['message'] ?? 'تم التسجيل'),
          backgroundColor: Colors.green,
        ));
        setState(() => _photo = null);
        _loadStatus();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res.errorMessage ?? 'فشل التسجيل'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _uploadReferencePhoto() async {
    await _takeSelfie();
    if (_photo == null) return;
    if (!mounted) return;
    setState(() => _checking = true);
    final repo = context.read<CachedRepository>();
    try {
      final bytes = await _photo!.readAsBytes();
      final res = await repo.postJson('/attendance/reference-photo', {'photo': base64Encode(bytes)});
      if (!mounted) return;
      if (res.data?['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('تم حفظ الصورة المرجعية'),
          backgroundColor: Colors.green,
        ));
        _loadStatus();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res.errorMessage ?? 'فشل حفظ الصورة المرجعية'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<bool> _verifyIdentity() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (!isSupported) {
        return await _confirmContinueWithoutAuth('الجهاز لا يدعم التحقق الحيوي');
      }

      final biometrics = canCheck ? await _localAuth.getAvailableBiometrics() : <BiometricType>[];
      final hasStrong = biometrics.contains(BiometricType.strong) || biometrics.contains(BiometricType.face);

      if (hasStrong) {
        final ok = await _localAuth.authenticate(
          localizedReason: 'الرجاء التحقق من هويتك لتسجيل الحضور/الانصراف',
          biometricOnly: false,
        );
        if (ok) return true;
      }

      // fallback: PIN/Pattern/Password
      final ok = await _localAuth.authenticate(
        localizedReason: 'الرجاء إدخال رمز PIN أو كلمة المرور للمتابعة',
        biometricOnly: false,
      );
      if (ok) return true;

      return await _confirmContinueWithoutAuth('لم يتم إعداد التحقق الحيوي على هذا الجهاز');
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.noBiometricsEnrolled ||
          e.code == LocalAuthExceptionCode.noBiometricHardware ||
          e.code == LocalAuthExceptionCode.noCredentialsSet) {
        return await _confirmContinueWithoutAuth('لم يتم إعداد التحقق الحيوي على هذا الجهاز');
      }
      return false;
    }
  }

  Future<bool> _confirmContinueWithoutAuth(String reason) async {
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تنبيه أمان'),
        content: Text('$reason. هل تريد المتابعة بدون تحقق حيوي؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('متابعة')),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final branch = _status?['branch'] as Map?;
    final clockIn = _status?['clock_in'];
    final clockOut = _status?['clock_out'];
    final strict = _status?['strict'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('بصمة الحضور / الانصراف')),
      body: RefreshIndicator(
        onRefresh: _loadStatus,
        child: Column(
          children: [
            OfflineBanner(message: _offlineNotice),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, textDirection: TextDirection.rtl))
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (branch != null)
                              Card(
                                child: ListTile(
                                  leading: const Icon(Icons.location_on),
                                  title: Text(branch['name']?.toString() ?? ''),
                                  subtitle: Text('النطاق المسموح: ${branch['allowed_radius_meters'] ?? 200} متر'),
                                ),
                              ),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                                      children: [
                                        _buildTimeBox('حضور', clockIn?.toString()),
                                        _buildTimeBox('انصراف', clockOut?.toString()),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    if (_photo != null)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(_photo!, height: 160, fit: BoxFit.cover),
                                      ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: _checking ? null : () => _check('in'),
                                            icon: _checking ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.login),
                                            label: Text(_checking ? 'جاري التحقق...' : 'تسجيل حضور'),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: _checking ? null : () => _check('out'),
                                            icon: const Icon(Icons.logout),
                                            label: const Text('تسجيل انصراف'),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (strict)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 12),
                                        child: Text('يجب أن تكون ضمن النطاق الجغرافي المسموح', style: TextStyle(color: Colors.orange, fontSize: 12)),
                                      ),
                                    if (_status?['face_recognition_required'] == true && _status?['has_reference_photo'] != true)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: ElevatedButton.icon(
                                          onPressed: _checking ? null : _uploadReferencePhoto,
                                          icon: _checking ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.face),
                                          label: const Text('رفع صورة وجه مرجعية'),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeBox(String label, String? value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(value ?? '—', style: const TextStyle(fontSize: 16, color: Colors.grey)),
      ],
    );
  }
}
