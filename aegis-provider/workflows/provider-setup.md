# Provider Setup Workflow

## 1. Key Installation
- `aegis provider set-key anthropic sk-ant-xxx` ile key ekle
- Keyring'e kaydedilir (duz metin hicbir yerde saklanmaz)
- `aegis provider test anthropic` ile baglantiyi dogrula

## 2. Model Discovery
- `aegis provider models anthropic` ile modelleri listele
- Cache otomatik tutulur (5 dk TTL)
- `--refresh` ile zorla yenileme

## 3. Cost Analysis
- `aegis provider cost` ile tum maliyetleri goster
- `aegis provider cost anthropic` ile tek provider
- Cost-aware routing icin veri topla

## 4. Router Configuration
- config.toml'da routing stratejisini belirle
- Fallback provider'lari sirala
- Token limitlerini yapilandir

## 5. Benchmark
- `aegis provider benchmark` ile latency testi
- 3-run average ile dogru sonuc
- Model performans karsilastirmasi
