// اختبار أساسي: يتأكد من أن التطبيق يبدأ بشاشة تسجيل الدخول قبل المصادقة.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:top_organic_app/main.dart';

void main() {
  testWidgets('يعرض التطبيق شاشة تسجيل الدخول عند بدء التشغيل', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const TopOrganicApp());
    await tester.pumpAndSettle();

    expect(find.text('Resto'), findsWidgets);
    expect(
      Theme.of(
        tester.element(find.text('Resto').first),
      ).textTheme.bodyMedium?.fontFamily,
      'Almarai',
    );
    expect(find.text('اسم المستخدم'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('رمز المؤسسة'), findsNothing);
  });
}
