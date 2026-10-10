---
name: aegis-eval
description: "SWE-bench and LiveCodeBench evaluation harness for AI coding agents with pass@k scoring, ScoreCard reports, and model comparison"
version: 2.0.0
author: aegisCode
category: quality
triggers:
  - eval
  - evaluate
  - benchmark
  - swe-bench
  - livecodebench
  - score
  - pass-at-k
  - harness
  - test suite
  - model comparison
  - agent evaluation
composes_with:
  - aegis-test
  - aegis-agent
  - aegis-provider
  - aegis-analyzer
---

# aegis-eval: Evaluation Harness

AI kodlama ajanlarını SWE-bench ve LiveCodeBench benchmarkları ile
değerlendirmek için kapsamlı bir framework. pass@k metrik hesaplaması,
detaylı ScoreCard raporları ve model karşılaştırma araçları içerir.

## Desteklenen Benchmarklar

### SWE-bench
Gerçek dünya GitHub issue'larından oluşan yazılım problemleri:

| Özellik | Açıklama |
|---------|----------|
| Veri Kaynağı | GitHub issue'ları + PR'lar |
| Doğrulama | fail-to-pass / pass-to-pass testleri |
| Çalıştırma | `aegis eval swe-bench <instance-id>` |
| Rapor | Çözüm oranı, token tüketimi, süre |

**Instance ID formatı:** `django__django-12345` veya `sympy__sympy-6789`

### LiveCodeBench
Competitive programming problemleri:

| Özellik | Açıklama |
|---------|----------|
| Kaynak | Codeforces, AtCoder, LeetCode |
| Doğrulama | Test case bazlı puanlama |
| Çalıştırma | `aegis eval live-code <problem-id>` |
| Rapor | Pass@1, Pass@5, Pass@10 |

## Skorlama ve Metrikler

### pass@k
pass@k metriği, modelin k denemede problemi çözme olasılığını ölçer:

```
pass@k = 1 - (n - c choose k) / (n choose k)
```

Burada:
- `n`: toplam deneme sayısı
- `c`: başarılı deneme sayısı
- `k`: değerlendirme denemesi sayısı

### ScoreCard
Her değerlendirme için detaylı ScoreCard raporu:

```json
{
  "benchmark": "swe-bench",
  "model": "claude-sonnet-4-6",
  "instances": 50,
  "resolved": 32,
  "pass_at_1": 0.64,
  "pass_at_5": 0.81,
  "avg_tokens": 45231,
  "avg_duration_s": 124.5,
  "total_cost": 0.45
}
```

## Rapor Türleri

1. **Instance Raporu:** Her bir instance için çözüm durumu, token sayısı, süre
2. **Model Raporu:** Tüm model için özet istatistikler
3. **Karşılaştırma Raporu:** Birden çok modeli yan yana karşılaştırma
4. **Trend Raporu:** Zaman içindeki performans değişimi

## Kullanım

```bash
# SWE-bench instance'ı çalıştır
aegis eval swe-bench django__django-17650

# LiveCodeBench problemi çalıştır
aegis eval live-code cf-1234A

# Karşılaştırma çalıştır
aegis eval compare claude-sonnet-4-6 gpt-4o

# ScoreCard raporu al
aegis eval report --benchmark swe-bench --model claude-sonnet-4-6

# Tüm benchmarkları çalıştır
aegis eval run-all
```

## Entegrasyon

- **aegis-provider** ile model yükler ve API çağrıları yapar
- **aegis-agent** ile ajan orkestrasyonu sağlar
- **aegis-test** ile test doğrulaması entegredir
- Sonuçlar SQLite'ye kaydedilir, `aegis eval report` ile sorgulanabilir

## Test Durumu

6 test ile doğrulanmıştır: eval yapısı, benchmark yükleme, skor hesaplama.
