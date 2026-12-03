# HR Profi — Flutter mobil ilova

VaksinaHR / HR Profi platformasi uchun xodim ilovasi. Backend: `https://hr-profi.uz` (yoki sozlamadan boshqa domen).

## Nima bor

- **Kirish** — `/api/auth/login` (cookie sessiya: `vh_access` / `vh_refresh`, `X-Requested-With: vaksina`, `X-Device-Id`)
- **Mening ish kunim** — `/api/v1/mobile/my` (rozilik, start/stop, GPS nuqtalar, SOS)
- **Telefon kamera** — `/api/v1/public/camera/{token}` (QR skaner, beat + snapshot, jonli rejim)

Hujjatlar asosi: `KAMERA-TELEFON.md`, `PLANS.md` (`mobile_tracking`), F32–F50 xodim oqimlari.

## Ishga tushirish

```bash
flutter pub get
flutter run
```

Server manzilini login ekranida yoki Sozlamada o‘zgartirish mumkin.

## Ruxsatlar

- Android: `CAMERA`, `ACCESS_FINE_LOCATION`, `INTERNET`
- iOS: `NSCameraUsageDescription`, `NSLocationWhenInUseUsageDescription`

Xodimda `mobile.own` ruxsati bo‘lishi kerak (ko‘chma kuzatuv). Kamera stansiya ochiq token bilan ishlaydi.
