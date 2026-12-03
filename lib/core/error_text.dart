import 'api_client.dart';

String errorText(Object? error) {
  if (error is ApiException) {
    return switch (error.code) {
      'invalid_credentials' => 'Login yoki parol noto‘g‘ri',
      'too_many_attempts' => 'Juda ko‘p urinish. Keyinroq qayta urinib ko‘ring',
      'device_pending' => 'Qurilma tasdiqlanishi kutilmoqda',
      'device_blocked' => 'Bu qurilma bloklangan',
      'device_unknown' => 'Noma’lum qurilma. Administrator tasdiqlashi kerak',
      'password_change_required' => 'Avval parolni almashtiring',
      'forbidden' => 'Ruxsat yo‘q',
      'no_permit' => 'Ko‘chma kuzatuv ruxsati berilmagan',
      'location_permission_required' => 'Joylashuv ruxsati kerak',
      'session_active' => 'Ish kuni allaqachon boshlangan',
      'no_session' => 'Faol sessiya yo‘q',
      'session_closed' => 'Sessiya yopildi',
      'outside_hours' || 'window_invalid' => 'Ish vaqtidan tashqarida',
      'not_authenticated' => 'Qayta kiring',
      'offline' => 'Tarmoq yo‘q yoki serverga ulanilmadi',
      'bad_snapshot' => 'Kadr yuborilmadi',
      'not_found' => 'Topilmadi',
      _ => 'Xato: ${error.code}',
    };
  }
  return 'Kutilmagan xato';
}
