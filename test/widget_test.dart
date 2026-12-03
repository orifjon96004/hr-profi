import 'package:flutter_test/flutter_test.dart';
import 'package:hr_profi_uz/core/config.dart';
import 'package:hr_profi_uz/models/mobile.dart';
import 'package:hr_profi_uz/models/user.dart';

void main() {
  test('AppUser permission wildcard', () {
    final user = AppUser(
      id: 1,
      login: 'ali',
      fullName: 'Ali',
      phone: null,
      locale: 'uz',
      mustChangePassword: false,
      roleKey: 'employee',
      roleNameUz: 'Xodim',
      permissions: {'mobile.*'},
    );
    expect(user.canMobileOwn, isTrue);
    expect(user.can('tasks.read'), isFalse);
  });

  test('MobileMy parses API payload', () {
    final my = MobileMy.fromJson({
      'employee': {'id': 7, 'name': 'Dilshod'},
      'permit': {
        'enabled': true,
        'interval_s': 60,
        'window_start': '08:00',
        'window_end': '20:00',
        'consent_at': '2026-12-03T05:00:00Z',
      },
      'session': null,
      'can_start': true,
      'reason': null,
      'privacy': {'retention_days': 30, 'only_in_session': true},
    });
    expect(my.employeeName, 'Dilshod');
    expect(my.permit?.hasConsent, isTrue);
    expect(my.canStart, isTrue);
  });

  test('default base url is https', () {
    expect(AppConfig.defaultBaseUrl.startsWith('https://'), isTrue);
  });
}
