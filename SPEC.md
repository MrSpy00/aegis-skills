# aegisCode Skill Specification (v1)

Built-in skills are markdown documents (`SKILL.md`) with YAML front matter,
optionally accompanied by a machine-readable `skill.toml` manifest. They are
loaded by the aegisCode skill engine and injected into the LLM system prompt
when trigger keywords match the user's request.

## Directory Layout

```
aegis-skills/
  INDEX.md                      # this registry
  SPEC.md                       # this spec
  <skill-name>/
    SKILL.md                    # human-readable skill (required)
    skill.toml                  # machine-readable manifest (optional)
    reference/                  # supporting docs (lazy-loaded)
    scripts/                    # helper scripts (lazy-loaded)
    workflows/                  # multi-step workflow definitions
    agents/                     # sub-agent prompt templates
```

## SKILL.md Front Matter

```yaml
---
name: <skill-name>              # must match directory name
description: "<one-line summary>"
version: "<semver>"
author: aegisCode
triggers:                       # keyword list for auto-activation
  - "keyword1"
  - "keyword2"
---
```

## skill.toml Manifest (optional, for Rust loader)

```toml
name = "<skill-name>"
version = "<semver>"
author = "aegisCode"
description = "<one-line summary>"
category = "<orchestration|engineering|quality|ops|design|mobile>"
enabled = true
triggers = ["keyword1", "keyword2"]
composes_with = ["other-skill"]
references = ["reference/file.md"]
```

## Activation Rules

1. **Trigger match**: user message contains a trigger keyword (case-insensitive,
   word-boundary aware).
2. **Lazy load**: only the matching `SKILL.md` is loaded; reference files are
   fetched on-demand when the skill references them.
3. **Token budget**: total injected skill content must not exceed 25% of the
   active model's context window. If exceeded, skills are ranked by relevance
   and truncated.
4. **Explicit override**: `aegis skill run <name>` forces activation regardless
   of triggers.
5. **Disable**: `aegis skill disable <name>` sets `enabled = false` in the
   user's runtime config.

## Authoring Guidelines

- **Language**: skill body may be Turkish or English; front matter is always
  English for parser compatibility.
- **Code examples**: language-tagged fenced code blocks. Keep examples
  self-contained and runnable.
- **No secrets**: skills must never contain API keys, tokens, or credentials.
- **No network**: skills are static text; runtime fetches happen via tools.
- **Size**: keep `SKILL.md` under 12KB. Split large content into `reference/`
  files for lazy loading.
