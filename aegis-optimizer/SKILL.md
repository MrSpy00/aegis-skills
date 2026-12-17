---
name: aegis-optimizer
description: "Aegis Performance Optimization Guide. Focuses on database query tuning, index optimization, frontend bundle reduction, SSR/hydration performance, caching strategies, load testing (k6), memory leak diagnostics, and latency auditing."
version: 2.1.0
author: aegisCode
triggers:
  - "optimize"
  - "performance"
  - "slow"
  - "benchmark"
  - "caching"
  - "load test"
  - "profiling"
  - "memory leak"
---

# ⚡ Aegis Performance Optimization Kılavuzu (v2.0)

Bu beceri; veritabanı sorgularını hızlandırmak, önbellekleme kurguları kurmak, önyüz paket boyutunu (bundle size) küçültmek ve bellek kaçaklarını teşhis etmek amacıyla oluşturulmuştur.

---

## 🗄️ Veritabanı Sorgu Optimizasyonu (N+1 Problemi & Joins)

Yavaş çalışan SQL sorgularını gidermek için:

- **Eager Loading**: İlişkili tabloları tek tek sorgulamak (N+1 problemi) yerine `JOIN` veya `Batch Loading` kullanın.
- **Sorgu Analizi**: Sorguları `EXPLAIN ANALYZE` ile analiz edin. Index Scan yerine Seq Scan görüyorsanız eksik indeksleri tanımlayın.

---

## 🧠 Önbellekleme Stratejisi (Caching & TTL)

- **Redis Caching**: Sık erişilen ve nadir güncellenen veriler için Redis katmanını devreye alın.
- **Cache Invalidation**: Önbellek verilerinin güncelliğini kaybetmemesi için mantıklı `TTL` (Time To Live) süreleri veya veritabanı güncellemelerinde cache temizleme (invalidation) tetikleyicileri kurgulayın.

#### 📄 Redis Caching & Cache-Aside Deseni Örneği
```typescript
import Redis from 'ioredis';

const redis = new Redis();

async function getCachedData(key: string, fetchFn: () => Promise<any>, ttlSeconds = 300) {
  const cached = await redis.get(key);
  if (cached) {
    return JSON.parse(cached);
  }

  // Cache Miss: Veriyi kaynaktan çek ve Redis'e yaz
  const freshData = await fetchFn();
  await redis.set(key, JSON.stringify(freshData), 'EX', ttlSeconds);
  return freshData;
}
```

---

## 🎨 Ön Yüz Performansı (Core Web Vitals)

Arayüzün hızlı ve kararlı olması için şu hedefleri gözetin:

1. **LCP (Largest Contentful Paint)**: Sayfanın ana içeriğinin yüklenme süresi (< 2.5s). Görselleri `WebP`/`AVIF` formatlarında sunun ve responsive boyutlandırın.
2. **FID (First Input Delay)**: Kullanıcının ilk etkileşimine verilen yanıt süresi (< 100ms). Büyük JS dosyalarını `lazy load` ile bölün.
3. **CLS (Cumulative Layout Shift)**: Sayfa düzenindeki beklenmedik kaymalar (< 0.1). Resim ve iframe alanlarına önceden genişlik/yükseklik (width/height) değerleri tanımlayın.

## ⚡ Güncel Performans Becerileri

- **`animation-performance`**: Compositor-only özellikler, ana thread dışı animasyon, jank teşhisi.
- **`fix-layout-shift`**: CLS, font/görsel yüklemesinde zıplama, tıklama öncesi kayan butonlar.
- **`performance-and-web-vitals`**: LCP/INP/CLS, Lighthouse, render-blocking kaynaklar.
- **`headroom`**: Profiler/log çıktısını bağlama almadan önce sıkıştırın.

**Kural**: Optimizasyona ölçümle başlayın; algılanan hız (perceived performance) ile gerçek metrikleri ayrı raporlayın.

---

