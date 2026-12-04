# Atölye Günlük

Flutter tabanlı, çevrimdışı Android atölye günlük iş ve arıza raporlama uygulaması.

## Gereksinimler
- Flutter stable
- Android SDK
- Java 17

## Yerelde çalıştırma
```bash
flutter pub get
flutter run
```

## APK oluşturma
```bash
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`

## GitHub Actions
Projeyi GitHub deposuna yükleyin. `main` veya `master` dalına push yapıldığında ya da Actions içinden `Build Android APK` manuel çalıştırıldığında analiz ve APK derlemesi yapılır. APK, Actions çalışmasının Artifacts bölümünde `atolye-gunluk-release-apk` adıyla bulunur.

## Veri
Uygulama verileri cihazın SQLite veritabanında tutulur. Kayıt olayları ve günlük rapor snapshot'ları yerel veritabanındadır.

## İlk sürüm kapsamı
- Arıza ve bekleyen iş ekleme/düzenleme/tamamlama/silme
- Tamamlanan işlerin yalnızca tamamlandığı günün raporunda gösterilmesi
- Tarih bazlı olay geçmişi ve günlük rapor arşivi
- Çöp kutusu, geri yükleme ve kalıcı silme onayı
- PNG rapor ön izlemesi ve Android paylaşım menüsü

Filo Bilgisi ve Diğer ekranları ilk iskelette yer tutucu olarak bırakılmıştır.
