---
name: aegis-workspace
description: "Multi-repository workspace management engine with parallel operations, cross-repo grep, batch git commands, and TOML config"
version: 2.0.0
author: aegisCode
category: orchestration
triggers:
  - workspace
  - multi-repo
  - cross-repo
  - git workspace
  - project management
  - monorepo
  - multiple repos
  - batch git
  - multi-project
composes_with:
  - aegis-all
  - aegis-agent
  - aegis-architect
---

# aegis-workspace: Multi-Repository Workspace Engine

Birden çok git reposu üzerinde paralel işlemler yapmanızı sağlar.
Tüm workspace üyelerinde aynı anda komut çalıştırabilir, grep yapabilir,
git status/pull işlemleri gerçekleştirebilirsiniz.

Engine (`WorkspaceEngine`) Tokio async + RwLock ile thread-safe çalışır.

## Komutlar

| Komut | Açıklama |
|-------|----------|
| `aegis workspace init <name>` | Yeni workspace oluştur |
| `aegis workspace list` | Workspace üyelerini listele |
| `aegis workspace add <path> [name]` | Yeni repo ekle |
| `aegis workspace remove <name>` | Repo çıkar |
| `aegis workspace switch <name>` | Repo'ya geçiş yap |
| `aegis workspace run <command>` | Tüm repolarda komut çalıştır |
| `aegis workspace grep <pattern>` | Cross-repo desen arama |
| `aegis workspace status` | Tüm repolarda git status |
| `aegis workspace pull` | Tüm repolarda ff-only pull |
| `aegis workspace diff` | Tüm repolarda git diff --stat |
| `aegis workspace show <name>` | Repo detayını göster |

## Özellikler

### Paralel Çalıştırma
- Tüm repolarda aynı anda komut çalıştırma (semaphore kontrollü)
- `max_parallel` ile eşzamanlılık sınırı (default: 4)
- Her repo için ayrı Tokio task + semaphore

### Cross-Repo Grep
```bash
# Tüm repolarda desen arama
aegis workspace grep "TODO|FIXME"
# Belirli dosya tipinde arama
aegis workspace grep "async fn" --include "*.rs"
```

### Git Status (Cache'li)
- `git_status_all()` çıktıyı cache'ler (`git_cache`)
- Ardışık status çağrıları hızlı döner

### Batch Operations
- `run_command()`: herhangi bir shell komutunu tüm repolarda çalıştırır
- Cross-repo refactoring: sed/awk ile toplu değişiklik
- Batch commit: tüm repolarda commit + push

## Yapılandırma (workspace.toml)

Workspace konfigürasyonu `.aegis/workspace.toml` dosyasında saklanır:

```toml
name = "my-workspace"
parallel_operations = true
max_parallel = 4
default_branch = "main"

[[members]]
name = "aegis-core"
path = "/home/user/projects/aegis-core"
remote_url = "https://github.com/user/aegis-core.git"
description = "Core engine crate"
tags = ["rust", "library"]
default_branch = "develop"
enabled = true

[[members]]
name = "aegis-tui"
path = "/home/user/projects/aegis-tui"
remote_url = "https://github.com/user/aegis-tui.git"
tags = ["rust", "tui", "frontend"]
enabled = true
```

## API

```rust
// Engine oluşturma
let engine = WorkspaceEngine::new(config);

// Member ekleme
engine.add_member(member).await;

// Paralel komut çalıştırma
let results = engine.run_command("cargo check").await;

// Cross-repo grep
let matches = engine.grep("unsafe", Some("*.rs")).await;

// Batch git operations
let statuses = engine.git_status_all().await;
let pulls = engine.git_pull_all().await;

// Config save/load
engine.save_to_file(&config_path).await?;
let loaded = WorkspaceEngine::load_from_file(&path).await?;
```

## Test Durumu

7 test ile doğrulanmıştır:
- `test_add_and_remove_member` — member ekleme/çıkarma
- `test_get_member` — member sorgulama
- `test_active_members_only_enabled` — aktif/enabled filtreleme
- `test_member_exists` — path varlığı kontrolü
- `test_workspace_config_serialization` — TOML serde round-trip
- `test_save_and_load` — dosyaya kaydetme/yükleme
- `test_empty_command_returns_empty` — boş workspace davranışı
