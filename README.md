<div align="center">

# aegis-skills

**A curated collection of 29 Agent Skills for AI coding agents**
**Yapay zeka kodlama ajanları için 29 Agent Skill koleksiyonu**

[![License](https://img.shields.io/badge/License-Apache%202.0-D22128?style=for-the-badge&logo=apache)](LICENSE)
[![Skills](https://img.shields.io/badge/Skills-29-7C3AED?style=for-the-badge&logo=markdown&logoColor=white)](INDEX.md)
[![Standard](https://img.shields.io/badge/Agent%20Skills-agentskills.io-0EA5E9?style=for-the-badge&logo=bookstack&logoColor=white)](https://agentskills.io)
[![aegisSoft](https://img.shields.io/badge/aegisSoft-aegissoft.com.tr-E11D48?style=for-the-badge&logo=globe&logoColor=white)](https://aegissoft.com.tr)

<br />

<a href="#turkce"><img src="assets/flag_tr.svg" alt="Türkçe" width="22" height="15" valign="middle" /> <strong>Türkçe</strong></a>
&nbsp;&nbsp;•&nbsp;&nbsp;
<a href="#english"><img src="assets/flag_gb.svg" alt="English" width="22" height="15" valign="middle" /> <strong>English</strong></a>

</div>

---

<a id="turkce"></a>
## <img src="assets/flag_tr.svg" alt="Türkçe" width="28" height="19" valign="middle" /> Türkçe

### aegis-skills Nedir?

**aegis-skills**, aegisSoft tarafından bakımı yapılan ve aegisCode'un yerleşik beceri motorunda kullanılan 29 Agent Skill'i tek depoda toplayan koleksiyonudur. Her beceri kendi klasöründe bir `SKILL.md` (insan tarafından okunan talimat) ve bir `skill.toml` (Rust yükleyicisi için makine okunur manifest) ile gelir. Klasör yapısı [Agent Skills](https://agentskills.io) açık standardına uyar: YAML frontmatter'ında `name` ve `description` alanları, isteğe bağlı olarak da `scripts/`, `references/`, `assets/` veya `workflows/` desteği bulunur.

Beceriler orkestrasyon, mimari, arka uç, veritabanı, gömülü sistem/Arduino, siber güvenlik, oyun geliştirme, VMware filo kontrolü, test, tasarım, mobil, DevOps ve otonom yönetim alanlarını kapsar. Tetikleyici anahtar kelimeler eşleştiğinde ajan yalnızca ilgili `SKILL.md` dosyasını yükler; referans dosyaları ihtiyaç anında okunur, böylece bağlam penceresi gereksiz şişmez.

### Beceri Tablosu

Tam makine okunur kayıt, tetikleyici kelimeler ve açıklamalar **[INDEX.md](INDEX.md)** içindedir. İnsan tarafından okunan listeleme aşağıda:

| Alan | Beceriler |
|------|-----------|
| Orkestrasyon | `aegis-all`, `aegis-godskill`, `aegis-agent`, `aegis-swarm`, `aegis-skillfind` |
| Mimari ve Mühendislik | `aegis-architect`, `aegis-backend`, `aegis-fullstackengineer`, `aegis-database`, `aegis-arduino` |
| Kendi Kendini Geliştirme | `aegis-selfdev`, `aegis-workspace` |
| Kalite ve Güvenlik | `aegis-analyzer`, `aegis-cybersec`, `aegis-reviewer`, `aegis-test`, `aegis-cleaner`, `aegis-eval` |
| Performans, Filo ve Operasyon | `aegis-optimizer`, `aegis-devops`, `aegis-saas`, `aegis-installer`, `aegis-vmware` |
| Tasarım, Oyun ve Dokümantasyon | `aegis-tasarim`, `aegis-gamedev`, `aegis-summary` |
| Mobil | `aegis-mobileapp` |
| Sağlayıcı ve Model Yönetimi | `aegis-provider` |
| Topluluk | `aegisops-ai` |

29 becerinin 28'i yerleşik, 1'i topluluk becerisidir. Biçim ve frontmatter kuralları **[SPEC.md](SPEC.md)** içinde belgelenmiştir.

### Kurulum

Agent Skills standardını okuyan herhangi bir istemciyle çalışır. Önerilen yöntem tek bir kanonik kopyayı `~/.agents/skills/` altında tutmak ve istemcilere bağlantı (symlink) veya kopya ile taşımaktır. Tüm kurulumu otomatik yapmak ve doğrulamak için depodaki `aegis-installer` becerisinin `scripts/audit.ps1` betiğini çalıştırabilirsiniz.

| Araç | Beceri klasörü |
|------|----------------|
| Kanonik (paylaşılan) | `~/.agents/skills/` |
| OpenCode | `~/.config/opencode/skills/` |
| Antigravity / Gemini | `~/.gemini/antigravity/skills/` ya da `~/.gemini/skills/` |
| Codex | `~/.codex/skills/` |
| Claude Code | `~/.claude/skills/` |
| Command Code | `~/.commandcode/skills/` |
| Hermes | `%LOCALAPPDATA%\hermes\skills\` |

Tek bir beceriyi elle kurma örneği:

```bash
cp -r aegis-backend ~/.agents/skills/
```

Kurulumdan sonra ajanı yeniden başlatın veya tüm istemcileri denetlemek için salt okunur doğrulama betiğini çalıştırın:

```powershell
powershell -ExecutionPolicy Bypass -File .\aegis-installer\scripts\audit.ps1
```

Betik hiçbir dosyaya yazmaz; hangi istemcilerin kurulu olduğunu, becerileri çözüp çözmediğini ve ölü bağlantı (symlink) olup olmadığını raporlar. Temiz kurulumda 0, sorun bulursa 1 koduyla çıkar.

### Bir Becerinin Yapısı

```text
aegis-skills/
├── README.md            # bu dosya (Türkçe + English)
├── INDEX.md             # makine okunur kayıt: tetikleyiciler + açıklamalar
├── SPEC.md              # biçim ve frontmatter şartnamesi
├── assets/              # README bayrak ikonları
├── aegis-*/SKILL.md     # beceri talimatı (zorunlu)
└── aegis-*/skill.toml   # Rust yükleyicisi manifesti (isteğe bağlı)
```

`SKILL.md` başındaki frontmatter örneği:

```yaml
---
name: aegis-backend
description: "Backend API, veritabanı ve servis mimarisi rehberi"
version: "1.0.0"
author: aegis
triggers:
  - "api"
  - "endpoint"
---
```

`skill.toml` manifesti aynı bilgiyi Rust yükleyicisi için taşır (`name`, `version`, `author`, `description`, `category`, `enabled`, `triggers`, `composes_with`, `references`).

### Katkı ve İletişim

- Yeni beceri eklerken klasör adı frontmatter `name` alanıyla birebir aynı olmalıdır; `INDEX.md` kaydını da güncelleyin.
- Yerel mutlak yollar veya kişisel token'lar eklemeyin; taşınabilir göreli yollar kullanın.
- Hata bildirimi ve öneriler: [GitHub Issues](https://github.com/MrSpy00/aegis-skills/issues)
- Web: [aegissoft.com.tr](https://aegissoft.com.tr) · E-posta: [aegissoft0@gmail.com](mailto:aegissoft0@gmail.com)

### Lisans

[Apache License 2.0](LICENSE) altında lisanslanmıştır. Tekil beceriler kendi frontmatter'larında farklı bir `license` alanı belirtirse o beceri için o lisans geçerlidir.

---

<a id="english"></a>
## <img src="assets/flag_gb.svg" alt="English" width="28" height="19" valign="middle" /> English

### What is aegis-skills?

**aegis-skills** is aegisSoft's collection of 29 Agent Skills used by the built-in skill engine in aegisCode. Each skill lives in its own folder with a `SKILL.md` (the human-readable instruction document) and a `skill.toml` (machine-readable manifest for the Rust loader). The layout follows the [Agent Skills](https://agentskills.io) open standard: YAML frontmatter with `name` and `description`, plus optional `scripts/`, `references/`, `assets/` or `workflows/` folders.

The skills cover orchestration, architecture, backend, database, embedded/Arduino, security, game development, VMware fleet control, testing, design, mobile, DevOps and autonomous governance. When trigger keywords match, an agent loads only the relevant `SKILL.md`; reference files are read on demand so the context window stays lean.

### Skill Table

The full machine-readable registry with trigger keywords and descriptions lives in **[INDEX.md](INDEX.md)**. The human-readable overview:

| Area | Skills |
|------|--------|
| Orchestration | `aegis-all`, `aegis-godskill`, `aegis-agent`, `aegis-swarm`, `aegis-skillfind` |
| Architecture & Engineering | `aegis-architect`, `aegis-backend`, `aegis-fullstackengineer`, `aegis-database`, `aegis-arduino` |
| Self-Development | `aegis-selfdev`, `aegis-workspace` |
| Quality & Security | `aegis-analyzer`, `aegis-cybersec`, `aegis-reviewer`, `aegis-test`, `aegis-cleaner`, `aegis-eval` |
| Performance, Fleet & Operations | `aegis-optimizer`, `aegis-devops`, `aegis-saas`, `aegis-installer`, `aegis-vmware` |
| Design, Game Dev & Documentation | `aegis-tasarim`, `aegis-gamedev`, `aegis-summary` |
| Mobile | `aegis-mobileapp` |
| Provider & Model Management | `aegis-provider` |
| Community | `aegisops-ai` |

Of the 29 skills, 28 are built-in and 1 is a community skill. The format and frontmatter rules are documented in **[SPEC.md](SPEC.md)**.

### Installation

Any client that reads the Agent Skills standard works. The recommended setup keeps one canonical copy under `~/.agents/skills/` and links (or copies) it into each client. To set up and verify the whole fleet automatically, run the `scripts/audit.ps1` script from the bundled `aegis-installer` skill.

| Client | Skill folder |
|--------|--------------|
| Canonical (shared) | `~/.agents/skills/` |
| OpenCode | `~/.config/opencode/skills/` |
| Antigravity / Gemini | `~/.gemini/antigravity/skills/` or `~/.gemini/skills/` |
| Codex | `~/.codex/skills/` |
| Claude Code | `~/.claude/skills/` |
| Command Code | `~/.commandcode/skills/` |
| Hermes | `%LOCALAPPDATA%\hermes\skills\` |

Manual install of a single skill:

```bash
cp -r aegis-backend ~/.agents/skills/
```

Restart the agent after installing, or run the read-only audit script to check every client:

```powershell
powershell -ExecutionPolicy Bypass -File .\aegis-installer\scripts\audit.ps1
```

The script writes nothing. It reports which clients exist, which skills they resolve, and whether any symlink is dead. It exits 0 on a clean setup and 1 when it finds problems.

### Repository Layout

```text
aegis-skills/
├── README.md            # this file (Turkish + English)
├── INDEX.md             # registry: trigger keywords + descriptions
├── SPEC.md              # skill format specification
├── assets/              # README flag icons
├── aegis-*/SKILL.md     # skill instructions (required)
└── aegis-*/skill.toml   # Rust loader manifest (optional)
```

Example `SKILL.md` frontmatter:

```yaml
---
name: aegis-backend
description: "Backend API, database and service architecture guide"
version: "1.0.0"
author: aegis
triggers:
  - "api"
  - "endpoint"
---
```

The `skill.toml` manifest carries the same information for the Rust loader (`name`, `version`, `author`, `description`, `category`, `enabled`, `triggers`, `composes_with`, `references`).

### Contributing and Contact

- When adding a skill, the folder name must match the frontmatter `name`; update the `INDEX.md` registry as well.
- Do not add absolute local paths or personal tokens; use portable relative paths.
- Bug reports and suggestions: [GitHub Issues](https://github.com/MrSpy00/aegis-skills/issues)
- Web: [aegissoft.com.tr](https://aegissoft.com.tr) · Email: [aegissoft0@gmail.com](mailto:aegissoft0@gmail.com)

### License

Licensed under the [Apache License 2.0](LICENSE). Individual skills may declare their own `license` field in their frontmatter, which takes precedence for that skill's content.
