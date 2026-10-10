# Self-Dev Evolution Workflow

## 1. Analyze Phase
- `aegis self-dev analyze-workspace` ile mevcut durumu al
- Hedef dosya(lar)ı belirle
- Bağımlılıkları analiz et

## 2. Plan Phase
- Değişiklik hedefini netleştir
- Hangi dosyaların değişeceğini belirle
- Risk değerlendirmesi yap (protected_crates kontrolü)

## 3. Implement Phase
- `aegis self-dev apply` ile değişiklikleri uygula
- Otomatik backup alınır (.rs.bak)
- `cargo check` ile derleme kontrolü

## 4. Verify Phase
- `aegis self-dev test` ile tüm testleri çalıştır
- `aegis self-dev clippy` ile kod kalitesini kontrol et
- Hata varsa otomatik rollback

## 5. Learn Phase
- Başarılı pattern'leri history'e kaydet
- Anti-pattern'leri güncelle
- Versiyon etiketini güncelle
