# Atölye Günlük

Flutter tabanlı, çevrimdışı Android atölye günlük ve arıza raporlama uygulaması.

## GitHub Actions ile APK

1. Proje dosyalarını repository ana dizinine yükleyin.
2. Actions > Build Android APK > Run workflow seçin.
3. Başarılı çalışmanın Artifacts bölümünden `atolye-gunluk-release-apk` dosyasını indirin.

Workflow Android platform dosyalarını oluşturur, Flutter bağımlılıklarını yükler, analiz yapar ve release APK üretir.

## Mevcut sürümde
- Arıza ve bekleyen iş kaydı ekleme, düzenleme, tamamlama ve silme
- Kayıt açılış tarihini seçebilme
- Açıklama alanının büyütülmesi
- Tamamlanan kayıtların açık listelerden çıkarılması
- Tamamlanan İşler ekranından yeni kayıt oluşturma
- Günlük tarihsel rapor ve arşiv
- PNG rapor önizlemesi ve Android paylaşım menüsü
- Raporda mavi özet alanı olmadan doğrudan Açık Arızalar bölümünün başlaması
- Açık arızalarda başlık, konum ve kalın tarih sıralaması

## Not
Excel içe/dışa aktarma, Filo Bilgisi tablosu ve tam uygulama yedeği/geri yükleme bu pakette henüz uygulanmamıştır; sonraki geliştirme adımıdır.
