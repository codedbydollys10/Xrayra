import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:xrayra/services/auth_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'registered doctor can sign in using persisted browser-safe storage',
    () async {
      final auth = AuthService.instance;

      final registration = await auth.registerDoctor(
        name: 'Test Doctor',
        email: 'doctor@example.com',
        registrationNo: 'PMC-12345',
        password: 'test-password',
      );

      final login = await auth.loginDoctor(
        email: 'DOCTOR@example.com',
        password: 'test-password',
      );

      expect(registration.success, isTrue);
      expect(login.success, isTrue);
      expect(login.doctor?.email, 'doctor@example.com');
    },
  );
}
