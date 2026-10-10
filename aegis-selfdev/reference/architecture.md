# SelfDev Architecture

## Core Components

### SelfDevEngine
- `analyze_file()` - SOURCE dosya analizi
- `analyze_workspace()` - Tüm workspace analizi
- `apply_change()` - Guvenli kod degisikligi + rollback
- `evolve()` - Tam evrim dongusu
- `run_cargo_check/test/clippy()` - Build dogrulama

### SelfDevConfig
- Workspace root, auto_test/commit, max_iterations
- Allowed/protected crates listesi

### EvolutionHistory
- Gecmis cycle'lar, ogrenilen pattern'ler
- Anti-pattern kaydi, versiyon takibi

## Rollback Mechanism
1. Backup: `.rs.bak` dosyasi
2. cargo check basarisizsa -> aninda geri al
3. cargo test basarisizsa -> otomatik geri al
4. Backup dosyasi basari durumunda silinir
