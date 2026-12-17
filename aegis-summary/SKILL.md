---
name: aegis-summary
description: "Aegis System Documentation & Summary Guide. Automates README orchestration, API documentation, design documents, release notes, commit rules, and Mermaid architectural diagrams."
version: 2.1.0
author: aegisCode
triggers:
  - "summary"
  - "documentation"
  - "readme"
  - "changelog"
  - "mermaid"
  - "adr"
---

# 📝 Aegis System Documentation & Summary Kılavuzu (v2.0)

Bu beceri; proje dokümantasyonunu (README, DESIGN.md), mimari karar kayıtlarını (ADR), sürüm günlüklerini (Changelog) otomatikleştirmek ve Mermaid mimari şemaları üretmek amacıyla oluşturulmuştur.

---

## 🎨 Mermaid Diyagram Kuralları

Mermaid şemaları oluştururken hata almamak için şu kurallara dikkat edin:

- **Özel Karakterler**: Parantez veya özel karakter barındıran düğüm (node) etiketlerini mutlaka çift tırnak içine alın (örn: `id["Label (Extra Info)"]`).
- **HTML Kullanımı**: Düğüm etiketlerinde asla HTML etiketleri (`<br>`, `<b>`) kullanmayın.
- **Modülerlik**: Şemaları çok karmaşıklaştırmadan, alt parçalar (subgraphs) halinde modüler çizin.

---

## 🏗️ Mimari Karar Kayıtları (ADR - Architecture Decision Records)

Sistemdeki kritik kararlar (örneğin veritabanı değişikliği, yeni dil seçimi) her zaman bir ADR belgesi ile kayıt altına alınmalıdır.

### 📄 Standart ADR Şablonu (Markdown)
```markdown
# ADR-001: GraphQL'den tRPC'ye Geçiş

## Durum
Kabul Edildi (Accepted)

## Bağlam (Context)
TypeScript tabanlı monorepo mimarimizde önyüz ile arka yüz arasındaki API iletişiminde tip güvenliğini sağlamak ve kod üretimini (codegen) ortadan kaldırmak istiyoruz.

## Karar
Backend and Frontend arasındaki tüm API haberleşmesi için tRPC kullanılacaktır.

## Sonuçlar
- Avantaj: Kod üretimine gerek kalmadan uçtan uca tip güvenliği.
- Dezavantaj: JavaScript/TypeScript harici sistemler için doğrudan API entegrasyonu zorlaşacaktır.
```

---

## 🏷️ Conventional Commits Standartları

Tüm commit mesajları sürüm yönetimi (changelog automation) için şu şablonu izlemelidir:

- `feat(scope): ...` -> Yeni bir özellik ekleme.
- `fix(scope): ...` -> Hata düzeltme.
- `docs(scope): ...` -> Dokümantasyon güncelleme.
- `refactor(scope): ...` -> Ne özellik ne hata düzeltmesi olan kod yapılandırma.

## 📊 Diyagram ve Sunum Üretimi (Güncel)

- **`archify`**: Kod veya gereksinimden doğrulanmış mimari, sequence, ERD, lifecycle diyagramları; etkileşimli HTML + koyu/açık tema + PNG/SVG/WebM dışa aktarma. Repository kanıtına dayalı diyagram için birincil seçim.
- **`diagram-design`**: Marka kimliğine uygun, tek sayfalık yüksek kalite diyagramlar (flow, timeline, quadrant, Wardley, Sankey ve daha fazlası); `draw.io`/Mermaid/Excalidraw içe aktarma.
- **`ppt-master`**: Düzenlenebilir PPTX sunum üretimi, mevcut şablon doldurma ve slayt yeniden kurgulama. Dokümantasyonun sunum çıktısı gerektiğinde kullanın.
- **`dembrandt`**: README/DESIGN.md'yi marka token'larıyla hizalı tutmak için canlı siteden renk/tipografi/spacing çıkarır.

**Kural**: Mermaid hızlı taslak için; `archify`/`diagram-design` ise teslim edilecek görsel için. Aynı diyagramı iki araçla üretip tutarsız bırakmayın.

---

