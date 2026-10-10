# aegisCode Built-in Skills

Machine-readable registry of the 23 skills (22 built-in + 1 community) shipped with aegisCode.
Each skill lives in its own directory with a `SKILL.md` (human-readable) and
optional `skill.toml` (machine-readable manifest for the Rust skill loader).

## Categories

### Orchestration
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-all](aegis-all/) | aegis, develop, project, feature, system, build, create, implement | Master orchestration; applies unified suite. |
| [aegis-godskill](aegis-godskill/) | godskill, orchestrate, autonomous, multi-agent, DAG pipeline, meta-skill, quality gate | One-agent army; routes skills, manages tokens, quality gates. |
| [aegis-agent](aegis-agent/) | agent, subagent, orchestrator, multi-agent, memory system, browser use, CDP, prompt tuning | Multi-agent workflows, memory, browser automation (CDP). |
| [aegis-skillfind](aegis-skillfind/) | skillfind, discover-skills, detect-tech, recommend skill, find skill, scan project, tech stack | Scans project to recommend relevant skills. |

### Architecture & Engineering
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-architect](aegis-architect/) | architecture, system design, DDD, C4, microservices, monorepo, Terraform, clean architecture | DDD, C4, event-driven, monorepo, Terraform IaC. |
| [aegis-backend](aegis-backend/) | backend, API, router, middleware, webhook, GraphQL, gRPC, tRPC, REST, dependency injection | REST/GraphQL/gRPC/tRPC, auth, rate-limiting, fp error handling. |
| [aegis-fullstackengineer](aegis-fullstackengineer/) | fullstack, full-stack, feature dev, end-to-end, frontend backend, API integration | Integrates frontend + backend for unified feature delivery. |
| [aegis-database](aegis-database/) | database, SQL, schema, PostgreSQL, MySQL, indexing, migration, NoSQL, ORM, Prisma, Drizzle | PostgreSQL/MySQL modeling, indexing, migrations, pooling. |

### Self-Development & Evolution
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-selfdev](aegis-selfdev/) | selfdev, self-dev, evolve, evolution, self-improve, self-heal, auto-fix, cargo, compile, refactor-self | Self-development mode: aegis modifies its own code. |
| [aegis-workspace](aegis-workspace/) | workspace, multi-repo, cross-repo, monorepo, project management, git workspace | Multi-repository workspace management engine. |

### Quality & Security
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-analyzer](aegis-analyzer/) | analyze, audit, security, vulnerability, OWASP, static analysis, threat model, penetration test | Security scans, code-smell audit, static analysis, diagnostics. |
| [aegis-reviewer](aegis-reviewer/) | review, code review, PR review, quality gate, feedback, pull request, diff review, approve | PR quality gates, style compliance, structured feedback. |
| [aegis-test](aegis-test/) | test, TDD, unit test, E2E, Playwright, visual regression, QA, jest, vitest, coverage, mock | TDD cycles, unit tests, E2E, visual diff, k6 load testing. |
| [aegis-cleaner](aegis-cleaner/) | clean, refactor, lint, format, tech debt, code smells, dead code, modernize, migration, dependency audit | Code smells, fp-ts transforms, dead code, dependency audit. |
| [aegis-eval](aegis-eval/) | eval, evaluate, benchmark, swe-bench, livecodebench, score, pass-at-k, harness, test suite | SWE-bench & LiveCodeBench evaluation harness. |

### Performance & Operations
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-optimizer](aegis-optimizer/) | optimize, performance, slow, benchmark, caching, load test, profiling, latency, bottleneck, bundle size | Query tuning, bundle reduction, caching, k6, memory leaks. |
| [aegis-devops](aegis-devops/) | devops, CI/CD, pipeline, Kubernetes, k8s, Docker, GitOps, observability, Helm, ArgoCD, monitoring | Pipelines, containers, K8s, IaC, observability, FinOps. |
| [aegis-saas](aegis-saas/) | SaaS, billing, Stripe, PayPal, subscription, MRR, LTV, CAC, churn, CRO, onboarding, pricing, revenue | Subscription billing, onboarding, CRO, MRR/LTV/CAC. |

### Design & Documentation
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-tasarim](aegis-tasarim/) | UI, UX, CSS, animation, 3D, WebGL, Three.js, motion, GSAP, Tailwind, design system, glassmorphism | Premium frontend design, motion principles, Kyle Zantos. |
| [aegis-summary](aegis-summary/) | documentation, README, changelog, Mermaid, ADR, architecture decision, release notes, diagram | README, API docs, design docs, Mermaid diagrams. |

### Mobile
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-mobileapp](aegis-mobileapp/) | mobile, iOS, Android, Flutter, React Native, Expo, SwiftUI, Kotlin, Compose, native bridge | iOS/Android native, React Native, Flutter, native bridges. |

### Provider & Model Management
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegis-provider](aegis-provider/) | provider, model, LLM, discovery, cost, benchmark, router, API key, token, pricing | Provider model discovery, cost analysis, benchmarking. |

### Community
| Skill | Trigger keywords | Description |
|-------|------------------|-------------|
| [aegisops-ai](aegisops-ai/) | aegisops, devsecops, finops, compliance, governance, guardrails, terraform drift, k8s compliance | Autonomous DevSecOps and FinOps guardrails; audits Linux kernel patches, Terraform cost drifts, and K8s compliance. |

## Skill Manifest Format (skill.toml)

Each skill directory MAY contain a `skill.toml` manifest for the Rust skill
loader (`aegis skill list` / `aegis skill run <name>`). Schema:

```toml
# skill.toml — machine-readable manifest for aegisCode skill loader.
name = "aegis-backend"          # unique identifier, matches directory
version = "2.0.0"               # semver
author = "aegisCode"
description = "short one-line summary"
category = "engineering"        # orchestration|engineering|quality|ops|design|mobile
enabled = true                  # can be toggled at runtime
triggers = ["backend", "api", "graphql", "grpc", "trpc"]
# Optional: skills this one depends on or composes with.
composes_with = ["aegis-architect", "aegis-reviewer"]
# Optional: reference files shipped with the skill (relative paths).
references = []
```

## Runtime Integration

Skills are loaded by `aegis skill list` and injected into the system prompt
when a user message matches trigger keywords. The loader (Phase 5) reads
`SKILL.md` front matter + optional `skill.toml`. Large reference files
(e.g. `aegis-tasarim/scripts/*.mjs`) are lazy-loaded only when the skill is
activated, keeping cold-start token cost low.
