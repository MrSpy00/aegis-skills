---
name: aegis-reviewer
description: "Aegis Code Review Excellence Guide. Governs code review workflows, PR quality gates, performance/security check reviews, code style compliance, and structured feedback comments."
version: 2.1.0
author: aegisCode
triggers:
  - "reviewer"
  - "code-review"
  - "review"
  - "pr"
  - "feedback"
---

# 🔍 Aegis Code Review Excellence Kılavuzu (v2.0)

Bu beceri; kod kalitesini, güvenliğini ve mimari standartları korumak için çekme isteklerinde (Pull Request - PR) İnceleme süreçleri işletmek, geri bildirim kalitesini artırmak ve onay standartlarını belirlemek amacıyla oluşturulmuştur.

---

## 📋 Kod İnceleme Metodolojisi & Standartları

- **PR Boyutu Limitleri**: Bir çekme isteğindeki değişiklik boyutu en fazla 300–400 satır (LOC) olmalıdır. Daha büyük değişikliklerin mantıksal alt parçalara bölünmesini isteyin.
- **Turnaround SLAs**: Kritik hataları önlemek ve geliştirici akışını kesintiye uğratmamak için çekme istekleri en geç 24 saat içinde incelenmelidir.

---

## 🏷️ Yapılandırılmış Geri Bildirim ve Önem Seviyeleri

Tüm inceleme yorumları, geliştiricinin önceliği net anlayabilmesi için aşağıdaki semantik etiketlerden biriyle başlamalıdır:

1. **`[CRITICAL]`**: Güvenlik açığı, bellek sızıntısı, veri kaybı riski veya derleme hatası barındıran ve PR birleşmeden önce **mutlaka** düzeltilmesi gereken durumlar.
2. **`[MAJOR]`**: Mimari kuralların ihlali, performans darboğazları, eksik hata kontrolü veya test eksiklikleri.
3. **`[MINOR]`**: Kod okunabilirliği, karmaşıklığı azaltacak küçük refactoring önerileri.
4. **`[SUGGESTION]`**: Alternatif algoritmik yaklaşımlar veya tasarım tercihleri.
5. **`[QUESTION]`**: Kodun işleyişi veya kararın arka planı hakkında bilgi alma amaçlı sorular.
6. **`[NITPICK]`**: Yazım hataları, isimlendirme iyileştirmeleri, format düzeltmeleri.

### 📝 Örnek Yorum Şablonları

> **[CRITICAL] SQL Injection Risk**
> * **Konum**: `controllers/user.controller.ts#L45`
> * **Sorun**: Kullanıcı girdisi (`req.query.username`) ham SQL sorgusuna doğrudan gömülmüş.
> * **Çözüm**: Parametrik sorgu veya ORM modeline geçilmeli.
> ```typescript
> // Öneri
> const user = await db.query('SELECT * FROM users WHERE username = $1', [username]);
> ```

---

## 🏗️ Mimari & Kod Kalitesi Kontrol Listesi (Checklist)

İnceleme esnasında şu 4 ana kategori titizlikle taranmalıdır:

### 🛡️ 1. Güvenlik & Doğrulama (Security)
- [ ] Girdiler doğru şemalarla (Zod/Pydantic) doğrulanmış mı?
- [ ] Kimlik doğrulama ve yetkilendirme (RBAC) kontrolleri eksiksiz mi?
- [ ] Hassas veriler (şifre, PII) maskelenmiş ve güvenli şekilde saklanıyor mu?

### ⚡ 2. Performans (Performance)
- [ ] Veritabanı sorgularında N+1 problemi var mı?
- [ ] Gereksiz döngüler ve pahalı nesne oluşturma işlemlerinden kaçınılmış mı?
- [ ] Doğru önbellekleme (caching) ve TTL kurgusu yapılmış mı?

### 📐 3. Mimari Uyum (Architecture)
- [ ] Bağımlılıklar doğru yönlü mü (örneğin domain katmanı dışarıya bağımlı olmamalı)?
- [ ] Tekil Sorumluluk İlkesi (SRP) ve Kuru Kod (DRY) prensiplerine uyulmuş mu?
- [ ] Yeni bağımlılıklar projenin genel yapısını bozuyor mu?

### 🧪 4. Test Kapsamı (Testing)
- [ ] Eklenen veya güncellenen mantıksal akışların birim (unit) testleri yazılmış mı?
- [ ] Kritik kullanıcı senaryoları E2E testleri ile korunmuş mu?
- [ ] Uç durumlar (edge cases) ve hata senaryoları test edilmiş mi?

## 🔀 İki Eksenli İnceleme ve Görsel PR

- **`code-review`**: Değişikliği iki eksende paralel inceler — **Standards** (repo'nun belgelenmiş kuralları) ve **Spec** (orijinal issue/istek). PR, branch veya "X'ten beri" incelemelerinde birincil akış budur.
- **`archify-pr`**: PR'da mimari, akış, şema veya async durum değişikliği varsa görsel walkthrough üretir; yorumlara Camo-güvenli diyagram ekler.
- **`karpathy-guidelines`**: Aşırı mühendislik, gereksiz soyutlama ve kontrolsüz değişiklikleri yakalamak için davranışsal kontrol listesi.
- **`headroom`**: Büyük diff/log çıktısını inceleme bağlamına almadan önce sıkıştırın; bulguları dosya:satır ile verin.

**Kural**: İnceleme sonucu her zaman `[CRITICAL]` → `[NITPICK]` ölçeğinde sınıflandırılır ve doğrulanmamış iddia "doğrulanmadı" olarak işaretlenir.

---

