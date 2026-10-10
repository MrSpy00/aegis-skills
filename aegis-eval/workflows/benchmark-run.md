# Benchmark Run Workflow

## 1. Preparation
- Model API key'lerinin dogru oldugunu dogrula
- Test ortaminin hazir oldugundan emin ol
- Hedef benchmark turunu sec (swe-bench / live-code)

## 2. Execution
- `aegis eval swe-bench <instance-id>` ile tek instance calistir
- veya `aegis eval run-all` ile toplu calistirma
- Her instance icin timeout (5 dk) ve token limiti (100K) uygula

## 3. Scoring
- pass@k metrik hesaplamasi
- Token ve sure raporlamasi
- Basarisiz instance'lar icin hata analizi

## 4. Reporting
- `aegis eval report` ile ScoreCard al
- Model karsilastirma raporu
- Trend analizi (birden fazla calisma varsa)
