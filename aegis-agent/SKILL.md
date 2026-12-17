---
name: aegis-agent
description: "Aegis AI Agent Orchestration & Systems Guide. Handles multi-agent workflows, parallel subagent dispatching, prompt tuning, long-term memory architectures, and browser automation via CDP."
version: 2.1.0
author: aegisCode
triggers:
  - "agent"
  - "subagent"
  - "orchestrator"
  - "parallel agents"
  - "memory system"
  - "prompt optimize"
  - "browser use"
  - "cdp"
---

# 🤖 Aegis AI Agent Orchestration & Systems Kılavuzu (v2.0)

Bu beceri; otonom yapay zeka ajanlarının, çoklu ajan sistemlerinin (multi-agent) ve otonom tarayıcı kontrol mekanizmalarının entegrasyonu, bellek ve prompt yönetimi için oluşturulmuştur.

---

## 👥 Çoklu Ajan Yönetimi & Paralelleştirme (Multi-Agent Workflows)

Ağır ve karmaşık görevleri tek bir LLM çağrısında çözmeye çalışmak yerine, bağımsız alt görevleri paralel alt ajanlara (`invoke_subagent`) devredin.

- **Orchestrator-Worker**: Master ajan planı çıkarır, işleri alt ajanlara dağıtır ve çıktıları birleştirir.
- **Baton-Passing (Ardışıl Döngü)**: Bir ajanın çıktısını diğer ajanın girdisi yaparak zincirleme (sequential pipeline) iş akışları kurgulayın.
- **Hierarchical (Hiyerarşik Yapı)**: Ajanları uzmanlıklarına göre gruplayın (örneğin UI Ajanı, DB Ajanı) ve her grubu bir "Supervisor" ajan üzerinden yönetin.

---

## 🧠 Ajan Bellek Sistemleri (Agent Memory Systems)

Ajanların bağlamını (context) kaybetmemesi ve oturumlar arası kararlarını hatırlaması için üç aşamalı bellek mimarisi kurgulayın:

1. **Short-Term Memory (Kısa Vadeli Bellek)**: Oturum içindeki tool çıktıları ve diyalog geçmişi. Token tasarrufu için gereksiz loglar silinmeli veya caveman formatında sıkıştırılmalıdır.
2. **Long-Term Memory (Uzun Vadeli Bellek)**: Kalıcı bilgiler için vektör veritabanları (pgvector, Pinecone) veya Key-Value veri depoları kullanılmalıdır.
3. **Graph Memory (İlişkisel Bellek)**: Kod tabanındaki sınıf, fonksiyon ve bağımlılık ilişkilerini bir Bilgi Grafiği (Knowledge Graph) şeklinde saklayın.

---

## 🌐 Otonom Tarayıcı Kontrolü (Browser Use & CDP)

Ajanlar tarayıcı otomasyonu (`browser-harness` veya Playwright) kullanırken şu kurallara uymalıdır:

- **Self-Healing Selectors**: Tarayıcıda bir eleman bulunamazsa, ajanın sayfadaki diğer nitelikleri (role, text, class) inceleyerek seçiciyi (selector) otomatik düzeltmesini (`self-healing`) sağlayın.
- **Anti-Bot Evading**: Doğal kaydırma (scroll), gerçekçi tıklama gecikmeleri (random delay) ve standart kullanıcı başlıkları (User-Agent) kullanarak bot engelleme sistemlerini aşın.

#### 📄 Playwright ile Self-Healing Selector Desen Örneği
```typescript
async function clickButtonWithFallback(page: any, primarySelector: string, fallbackText: string) {
  try {
    // Öncelikli seçiciyi dene
    await page.click(primarySelector, { timeout: 5000 });
  } catch (error) {
    console.warn(`[Self-Healing] Primary selector ${primarySelector} failed. Trying fallback text...`);
    // Metin tabanlı seçici ile kendini iyileştir
    await page.click(`text="${fallbackText}"`, { timeout: 5000 });
  }
}
```

## 🕸️ Bilgi Grafiği Belleği (Understand / Graphify)

- **`understand`**: Kod tabanını `.ua/knowledge-graph.json` dosyasına dönüştürür; dosya/fonksiyon/sınıf düğümleri, ilişkiler ve katman bilgisiyle gezilebilir dashboard üretir. Yeni bir kod tabanına girerken ilk adım.
- **`graphify`**: tree-sitter ile yerel, deterministik kod grafiği üretir (LLM'siz). `graphify` CLI kuruluysa büyük repolarda bağlam maliyetini düşürür.
- **Kural**: Uzun ömürlü bellek için serbest metin yerine grafik düğümleri + ADR/GLOSSARY kayıtları kullanın (`domain-modeling`).

## 🗜️ Bağlam Sıkıştırma (Headroom)

- **`headroom`**: JSON tool çıktısı, build log'ları, grep sonuçları ve uzun kaynak dosyaları bağlama koymadan önce sıkıştırır (proxy gerekmez, Python stdlib).
- Alt ajanlara yalnızca görev spesifikasyonu + ilgili dosya diff'i verin; tam transcript göndermeyin.
- Sıkıştırma sonrası orijinal dosya yollarını ve satır numaralarını koruyun; kanıt gerekiyorsa ham çıktıyı dosyaya yazıp özeti bağlama alın.

---

