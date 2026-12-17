---
name: aegis-all
description: "Aegis Master Orchestration Skill. Triggers on any coding, design, optimization, review, or architecture task to apply the complete unified suite of Aegis development rules."
version: 2.1.0
author: aegisCode
triggers:
  - "aegis"
  - "aegis-all"
  - "develop"
  - "project"
  - "application"
  - "feature"
  - "system"
---

# 👑 Aegis Master Orchestration Kılavuzu (v2.0)

Bu beceri; sistemdeki tüm özel Aegis becerilerinin (tasarım, arka uç, veritabanı, test, optimizasyon, mobil, mimari, devops) kurallarını, ilkelerini ve standartlarını tek bir çatı altında toplayan ve koordine eden **Master Orchestrator** becerisidir.

---

## 🛠️ Aegis Becerileri ve Görev Dağılımı (Sub-Skill Index)

Herhangi bir geliştirme, analiz veya optimizasyon görevinde, görevin kapsamına göre ilgili alt Aegis becerisini devreye alın veya onun kurallarını rehber edinin:

```mermaid
graph TD
    All[aegis-all Master Router] --> God[aegis-godskill Meta-Orchestration]
    All --> Frontend[Frontend & UI]
    All --> Backend[Backend & Database]
    All --> Quality[Quality & Operations]
    
    Frontend --> Tasarim[aegis-tasarim UI/UX]
    Frontend --> Fullstack[aegis-fullstackengineer]
    
    Backend --> DB[aegis-database Relational/NoSQL]
    Backend --> BE[aegis-backend API/Workers]
    Backend --> Arch[aegis-architect DDD/C4]
    
    Quality --> Test[aegis-test TDD/Playwright]
    Quality --> Devops[aegis-devops CI/CD/IaC]
    Quality --> Analyzer[aegis-analyzer OWASP/Security]
    Quality --> Reviewer[aegis-reviewer PR Checklists]
```

---

## 📐 Master İşleyiş Yönergesi (Orchestration Workflow)

1. **Aegis-GodSkill Tercihi**: Çok büyük, belirsiz ve otonom görevlerde, öncelikle `aegis-godskill` kurallarını ve yönlendirmelerini esas alın.
2. **Kesişen Kuralları Birleştirin**: İlgili alt becerilerin standartlarını (Örn: `aegis-tasarim` ve `aegis-database`) aynı anda uygulayarak uyumsuzlukları önleyin.
3. **Kaliteyi Denetleyin**: Değişiklikleri tamamlamadan önce `aegis-reviewer` kurallarına göre bir öz denetim yapın.

---

## 🚫 Skill Conflict Resolution Rules

Farklı alt becerilerin kuralları çakıştığında aşağıdaki hiyerarşiyi uygulayın:

1. **Security & Safety (`aegis-analyzer`)** her zaman en yüksek önceliğe sahiptir. Güvenlik açığı oluşturan hiçbir tasarım veya backend optimizasyonuna izin verilmez.
2. **Architecture Boundary Enforcement (`aegis-architect`)**, kod kolaylaştırma veya hızlı yazım kurallarından önceliklidir.
3. **UX Polish (`aegis-tasarim`)**, kod sadeliğinden (`aegis-cleaner`) önceliklidir. Estetik açıdan üstün olan arayüz yapısı korunmalıdır.

---

## 🔄 Token Tracking & Provider Architecture

aegisCode uses a unified token tracking system:

- **Global counters**: `GLOBAL_TOKENS_IN` / `GLOBAL_TOKENS_OUT` in `aegis-providers/src/types.rs` — updated atomically by ALL provider implementations on every `complete()` / `stream_complete()` call.
- **`CompletionResponse::track_globally()`**: Automatically called by Anthropic, OpenAI, and all derived providers. Ensure any NEW provider implementation calls this method when producing `CompletionResponse`.
- **TUI displays**: The system panel, `/status`, `/metrics`, and `/tokens` commands all read from the canonical global counters.

### Provider Authentication
- **Canonical `resolve_api_key()`**: Lives in `aegis-providers/src/factory.rs` (public). Uses `aegis_security::credentials::resolve()` as the single entry point: env var → OS keyring → empty.
- **CLI `create_provider()`**: Delegates to `factory::create_from_entry()` where possible; falls back to model-name heuristics using the canonical `resolve_api_key()`.
- **No duplicated `resolve_api_key`**: The old local version in `commands.rs` has been removed.

### Agent Execution
- **ReActExecutor**: The `ExecuteTool` step now looks up the actual pending tool call from the agent's last message (via `call_id` match) instead of hardcoding `"shell"`.
- **ACP `aegis/apply`**: Now applies real unified diffs to files on disk — supports `diff --git`, unified hunks, and SEARCH/REPLACE formats.

## 📋 Recently Fixed Issues

| Issue | Fix |
|-------|-----|
| TOKENS_IN/TOKENS_OUT always 0 in TUI | Added `GLOBAL_TOKENS_IN`/`GLOBAL_TOKENS_OUT` statics to providers; all providers now call `track_globally()` |
| Duplicate `resolve_api_key` | Removed from `commands.rs`; canonical version in `factory.rs` is now public |
| CLI `create_provider` uses own logic | Refactored to use `factory::create_from_entry()` + canonical `resolve_api_key()` |
| ReActExecutor hardcodes "shell" tool | Now looks up actual pending tool call from agent's last message |
| ACP `aegis/apply` returns fake success | Now applies real unified diffs to files |
| Dead code annotations (37 → cleaned) | Removed unnecessary `#[allow(dead_code)]` annotations |

## 🧩 Genişletilmiş Aegis Ailesi ve Güncel Ekosistem

Aegis ekosistemindeki 29 beceri şu gruplara ayrılır:

- **Çekirdek yönlendiriciler:** `aegis-all`, `aegis-godskill`, `aegis-skillfind`
- **Mühendislik:** `aegis-architect`, `aegis-backend`, `aegis-database`, `aegis-devops`, `aegis-fullstackengineer`, `aegis-mobileapp`, `aegis-optimizer`, `aegis-cleaner`, `aegis-test`, `aegis-reviewer`, `aegis-summary`
- **Alan uzmanlığı:** `aegis-tasarim`, `aegis-gamedev`, `aegis-arduino`, `aegis-cybersec`, `aegis-vmware`, `aegis-saas`, `aegis-eval`, `aegis-provider`, `aegis-selfdev`, `aegis-workspace`
- **Ajan / operasyon:** `aegis-agent`, `aegis-swarm`, `aegis-installer`, `aegisops-ai`
- **Güvenlik:** `aegis-analyzer`

### Önerilen Ekosistem Becerileri

| İhtiyaç | Beceri |
|---|---|
| Kod tabanını anlama / bilgi grafiği | `understand`, `graphify` |
| Bağlam/token sıkıştırma | `headroom` |
| İki eksenli kod incelemesi | `code-review`, `karpathy-guidelines` |
| Tasarım ve UI craft | `design-taste-frontend`, `oil-ui`, `interface-design`, `better-interface` |
| Diyagram / mimari görselleştirme | `archify`, `diagram-design` |
| Sunum / PPTX | `ppt-master` |
| Pazarlama ve büyüme | `marketing-plan`, `cro`, `pricing`, `copywriting`, `analytics` |
| Araştırma / son 30 gün | `research`, `last30days` |
| Kariyer / iş arama | `career-ops` |

---

