---
name: aegis-provider
description: "Provider model discovery, cost analysis, benchmarking for 40+ LLM providers with dynamic routing, caching, and fallback chains"
version: 2.0.0
author: aegisCode
category: operations
triggers:
  - provider
  - model
  - LLM
  - discovery
  - cost
  - benchmark
  - router
  - API key
  - token
  - pricing
  - model list
  - model comparison
  - latency test
  - provider switch
  - cost analysis
composes_with:
  - aegis-config
  - aegis-eval
  - aegis-agent
---

# aegis-provider: Provider & Model Management

40+ LLM provider için model keşfi, maliyet analizi ve benchmarking.
Router ile dinamik yönlendirme, fallback zinciri ve cache mekanizması içerir.

## Komutlar

| Komut | Açıklama |
|-------|----------|
| `aegis provider list` | Tüm providerları listele |
| `aegis provider models <name>` | Provider modellerini göster |
| `aegis provider test <name>` | Provider bağlantısını test et |
| `aegis provider cost [name]` | Maliyet raporu (detaylı MTok) |
| `aegis provider set-key <name> <key>` | API key kaydet (keyring'e) |
| `aegis provider remove-key <name>` | API key sil |
| `aegis provider benchmark [name]` | Latency benchmark (3-run avg) |
| `aegis provider list-keys` | Kayıtlı key'leri listele |
| `aegis provider router` | Router yapılandırmasını göster |

## Model Kataloğu

Önceden tanımlı model bilgileri (15+ model):

| Model | Context | Tools | Vision | Streaming | Giriş/MTok | Çıkış/MTok |
|-------|---------|-------|--------|-----------|-----------|------------|
| Claude Sonnet 4-6 | 200K | ✅ | ✅ | ✅ | $3.00 | $15.00 |
| Claude Haiku 3.5 | 200K | ✅ | ✅ | ✅ | $0.80 | $4.00 |
| GPT-4o | 128K | ✅ | ✅ | ✅ | $2.50 | $10.00 |
| GPT-4o Mini | 128K | ✅ | ✅ | ✅ | $0.15 | $0.60 |
| Gemini 2.0 Flash | 1M | ✅ | ✅ | ✅ | $0.10 | $0.40 |
| DeepSeek V3 | 128K | ✅ | ❌ | ✅ | $0.27 | $1.10 |
| Mistral Large 2 | 128K | ✅ | ✅ | ✅ | $2.00 | $6.00 |
| Grok 2 | 128K | ❌ | ✅ | ✅ | $2.00 | $10.00 |
| Llama 3 (Ollama) | 128K | ✅ | ❌ | ✅ | $0.00 | $0.00 |

## Router

Router, maliyet odaklı dinamik yönlendirme yapar:

```rust
// Router özellikleri:
// - Cost-aware cheapest_for(estimated_tokens) seçimi
// - Exponential backoff + jitter ile retry
// - Fallback zinciri (provider kullanılamazsa diğerine geçer)
// - Hata sınıflandırması (Auth/BadRequest retry edilmez)
// - is_retryable() kontrolü
```

### Router Stratejileri
- **cost-first**: En ucuz provider'ı seçer
- **latency-first**: En hızlı provider'ı seçer
- **quality-first**: En yetenekli provider'ı seçer
- **fallback-only**: Sadece ana provider düşerse yedek kullanır

## Provider Formatı

Her provider için config anahtarı:

| Provider | Config Key | Endpoint |
|----------|-----------|----------|
| Anthropic | `ANTHROPIC_API_KEY` | `api.anthropic.com` |
| OpenAI | `OPENAI_API_KEY` | `api.openai.com` |
| Gemini | `GEMINI_API_KEY` | `generativelanguage.googleapis.com` |
| DeepSeek | `DEEPSEEK_API_KEY` | `api.deepseek.com` |
| Ollama | (none) | `localhost:11434` |

## Model Cache

API üzerinden keşfedilen modeller otomatik cache'lenir:
- 5 dakika TTL (varsayılan)
- İsteğe bağlı persistent cache (JSON)
- Cache dosyası: `.aegis/provider-cache.json`
- `aegis provider models --refresh` ile zorla yenileme

## Maliyet Hesaplama

```rust
// Her provider için
fn estimate_cost(&self, input_tokens: u32, output_tokens: u32) -> f64;
fn cheapest_for(tokens: u32) -> &dyn LlmProvider;
```

Maliyetler MTok (milyon token) başına USD cinsindendir.
Güncel fiyatlar için: `aegis provider cost`
