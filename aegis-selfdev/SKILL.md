---
name: aegis-selfdev
description: "Self-Development Mode — aegis evolves its own source code with controlled evolution cycle, rollback, and pattern learning"
version: 2.0.0
author: aegisCode
category: self-development
triggers:
  - selfdev
  - self-dev
  - evolve
  - evolution
  - self-improve
  - self-heal
  - auto-fix
  - cargo check
  - cargo clippy
  - analyze workspace
  - refactor-self
  - modify source
  - code analysis
composes_with:
  - aegis-test
  - aegis-cleaner
  - aegis-optimizer
  - aegis-analyzer
---

# aegis-selfdev: Self-Development Mode

aegisCode kendi kaynak kodunu okuyabilir, analiz edebilir, değiştirebilir,
derleyebilir ve test edebilir. Bu skill, kontrollü bir evrim döngüsünde
çalışır ve hata durumunda otomatik rollback yapar. LLM destekli kod
değişiklikleri ile kendini geliştirebilir.

## Komutlar

| Komut | Açıklama |
|-------|----------|
| `aegis self-dev analyze [path]` | Dosya veya workspace analizi |
| `aegis self-dev analyze-workspace` | Tüm workspace'i analiz et |
| `aegis self-dev evolve <goal> [files]` | Evrim döngüsü başlat |
| `aegis self-dev history` | Evrim geçmişini göster |
| `aegis self-dev check` | `cargo check` çalıştır |
| `aegis self-dev clippy` | `cargo clippy` çalıştır |
| `aegis self-dev test` | `cargo test` çalıştır |
| `aegis self-dev apply <file> <old> <new>` | Kod değişikliği uygula |
| `aegis self-dev list-files` | Kaynak dosyaları listele |
| `aegis self-dev patterns` | Öğrenilen pattern'leri göster |

## Evrim Döngüsü

**5 Aşamalı Kontrollü Evrim:**

```
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│ Analyze  │───▶│Implement │───▶│ Verify   │───▶│  Learn   │───▶│  Commit  │
│ (Oku)    │    │ (Değiş)  │    │ (Test)   │    │ (Kaydet) │    │ (Git)    │
└──────────┘    └──────────┘    └──────────┘    └──────────┘    └──────────┘
                      │               │
                      ▼               ▼
                 ┌──────────┐   ┌──────────┐
                 │ Rollback │◀──│  Hata!   │
                 │ (Geri Al)│   │          │
                 └──────────┘   └──────────┘
```

1. **Analyze** — Kaynak kodu yapısal olarak analiz eder (import'lar, struct'lar, fn'ler, test'ler)
2. **Implement** — LLM destekli kod değişiklikleri uygular (otelik backup alır)
3. **Verify** — `cargo check` + `cargo test` ile doğrular, hata varsa rollback
4. **Learn** — Başarılı kalıpları evrim geçmişine kaydeder, anti-pattern'leri not eder
5. **Commit** — Başarılı değişiklikleri git commit olarak kaydeder

## Analiz Çıktıları

**Dosya Analizi:** extension, line_count, char_count, imports, structs, functions, tests
**Crate Analizi:** file_count, line_count, function_count, test_count, struct_count
**Workspace Analizi:** total_files, total_lines, by_crate (HashMap)

## Pattern Learning

Engine başarılı değişikliklerden pattern'leri öğrenir:

### Learned Patterns (Varsayılan)
- `error-handling: use thiserror for library, anyhow for binary`
- `async: prefer tokio runtime with multi-thread`
- `config: use serde + toml for all config types`

### Anti-Patterns
- `panic in library code`
- `unwrap in production path`
- `hardcoded API keys`

## Yapılandırma

```toml
[SelfDevConfig]
workspace_root = "."        # Cargo workspace root
auto_test = true            # Auto-run tests after changes
auto_commit = false          # Auto-create git commits
max_iterations = 10          # Max evrim döngüsü
check_before_test = true     # Run cargo check before tests
allowed_crates = []          # İzin verilen crate'ler
protected_crates = ["aegis-security"]  # Korunan crate'ler
```

## Güvenlik

- Değişiklik öncesi otomatik `.rs.bak` yedekleme
- `cargo check` başarısız olursa anında rollback
- `cargo test` başarısız olursa otomatik geri alma
- `protected_crates` ile kritik modülleri koruma
- Yalnızca `.rs` dosyalarında değişiklik
