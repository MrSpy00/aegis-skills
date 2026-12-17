---
name: aegis-analyzer
description: "Aegis Code Diagnostics & Security Audit Guide. Integrates security scans (OWASP, vulnerabilities), code-smell auditing, static analysis, log tracing, and incident diagnostics."
version: 2.1.0
author: aegisCode
triggers:
  - "analyze"
  - "audit"
  - "security"
  - "vulnerability"
  - "debug"
  - "logs"
  - "owasp"
  - "static analysis"
---

# 🛡️ Aegis Code Diagnostics & Security Audit Kılavuzu (v2.0)

Bu beceri; kod tabanındaki güvenlik açıklarını, mantıksal hataları, uyumluluk sorunlarını ve yapısal zayıflıkları derinlemesine analiz etmek, OWASP Top 10 standartlarına uyum sağlamak ve olay yönetimini (incident response) işletmek için oluşturulmuştur.

---

## 🚨 OWASP Top 10 ve Güvenli Kodlama Standartları

Uygulamanın güvenliğini sağlamak için aşağıdaki en kritik zafiyetlere karşı kod taraması yapılmalı ve düzeltilmelidir:

### 1. A01:2021-Broken Access Control (Kırık Yetkilendirme)
İstemciden gelen isteklerde rol ve yetki kontrollerini (RBAC/ABAC) sadece önyüzde değil, mutlaka arka yüzde her istek için yapın.

#### ❌ Hatalı Yapı (SQL Injection & Broken Access Control)
```typescript
app.get('/api/users/:id', async (req, res) => {
  // SQL Injection zafiyeti ve yetkisiz veri erişimi (IDOR)
  const query = `SELECT * FROM users WHERE id = '${req.params.id}'`;
  const user = await db.query(query);
  res.json(user);
});
```

####  Güvenli Yapı (Parametrik Sorgu & Yetki Kontrolü)
```typescript
app.get('/api/users/:id', authenticateToken, checkPermission('read_user'), async (req, res) => {
  // Parametrik sorgu ile SQL Injection engellenir, kullanıcı yetkisi kontrol edilir
  const userId = req.params.id;
  if (req.user.role !== 'admin' && req.user.id !== userId) {
    return res.status(403).json({ error: "Access Denied" });
  }
  const user = await db.query('SELECT id, email, role FROM users WHERE id = $1', [userId]);
  res.json(user.rows[0]);
});
```

### 2. A03:2021-Injection (Enjeksiyon Açıkları)
Kullanıcı girdilerini parametrik sorgular (ORM/Query Builder) haricinde ham (raw) SQL sorgularına asla doğrudan yerleştirmeyin. Kullanıcı girdilerini sıkı şemalarla (`Zod`, `Pydantic`) doğrulayın.

---

## 🤖 AI & Ajan Güvenliği (OWASP for LLM Apps)

Ajanlı ve yapay zekalı uygulamalarda ek güvenlik katmanları kurgulanmalıdır:

1. **Prompt Injection Önleme**: Kullanıcı girdilerini sistem promptlarından ayırın. Girişleri temizlemek için LLM öncesi doğrulama katmanları (moderation filters) yerleştirin.
2. **Identity & Audit Trails**: Her ajanı benzersiz bir servis hesabı kimliği ile çalıştırın ve gerçekleştirdiği tüm eylemleri (dosya okuma, komut çalıştırma) değiştirilemez log günlüklerine kaydedin.
3. **Agent-Based Access Control (ABAC)**: Ajanların araç (tool) kullanım izinlerini sınırlandırın. Örneğin, veri silen veya dışarıya istek gönderen araçlar çalıştırılmadan önce insan onayı (HITL) zorunlu tutulmalıdır.

---

## 🔍 Statik & Dinamik Güvenlik Taramaları (SAST/DAST)

Geliştirme boru hattına aşağıdaki otomatik tarama araçları dahil edilmelidir:

### 📄 Semgrep Yapılandırma Şablonu (.semgrep.yml)
```yaml
rules:
  - id: detect-raw-sql
    pattern: $DB.query("... " + $VAR + " ...")
    message: "Potential SQL Injection. Use parameterized queries instead."
    languages: [javascript, typescript]
    severity: ERROR
```

- **Snyk/Trivy**: Üçüncü parti paket bağımlılıklarında (dependencies) ve Docker imajlarında bilinen güvenlik açıklarını (CVE) tespit etmek için çalıştırılmalıdır.
- **GitLeaks**: Kod deposuna kazara sızdırılan API anahtarlarını, şifreleri ve sertifikaları yakalamak için pre-commit veya CI aşamalarında çalıştırılmalıdır.

---

## 🛠️ Olay Müdahale Planı (Incident Response Runbook)

Güvenlik ihlali veya kesinti anında aşağıdaki acil müdahale adımları işletilmelidir:

```
  [1. TESPİT] ──> [2. İZOLE ET] ──> [3. ANALİZ] ──> [4. DÜZELT] ──> [5. DERS ÇIKAR]
```

1. **İzole Etme (Containment)**: Etkilenen sunucuyu veya servisi ağdan izole edin. API anahtarlarını ve veritabanı parolalarını hemen iptal edip yenileyin.
2. **Kök Neden Analizi (Root Cause Analysis)**: Log toplama platformundan (Loki/Elasticsearch) ihlalin başladığı zaman aralığındaki tüm logları ve istekleri süzün.
3. **Düzeltme ve Yama (Remediation)**: Güvenlik açığını gideren yamayı hazırlayın, test edin ve CI/CD pipeline üzerinden dağıtın.
4. **Dokümantasyon (Post-Mortem)**: Olayın nasıl gerçekleştiğini, etkilerini ve gelecekte nasıl önleneceğini anlatan bir Post-Mortem raporu hazırlayın.

## 🔎 Güncel Analiz ve Anlama Becerileri

- **`understand`**: Kod tabanı bilgi grafiği; saldırı yüzeyi ve veri akışlarını görselleştirme.
- **`graphify`**: Yerel, deterministik bağımlılık grafiği; büyük repolarda hızlı keşif.
- **`code-review`**: Güvenlik bulgularını Standart + Spec ekseninde sınıflandırma.
- **`karpathy-guidelines`**: Gereksiz karmaşıklık ve varsayım hatalarını yakalama.

**Kural**: Güvenlik bulgusu kanıt (dosya:satır, komut çıktısı, PoC) olmadan raporlanmaz.

---

