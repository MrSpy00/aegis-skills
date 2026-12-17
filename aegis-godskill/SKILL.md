---
name: aegis-godskill
description: "The Ultimate Meta-Skill and One-Agent Army Orchestrator. Dynamically scans projects, discovers and routes specialized skills, coordinates multi-agent DAG pipelines, integrates MCP servers, manages token-context engineering, and enforces strict quality gates with self-healing recovery loops."
version: 2.1.0
author: aegisCode
triggers:
  - "godskill"
  - "orchestrate"
  - "autonomous"
  - "solve"
  - "build-project"
  - "multi-agent"
---

# 👑 Aegis GodSkill: The One-Agent Army Orchestrator (Meta-Orchestrator v2.0)

Aegis GodSkill is the ultimate meta-skill designed to handle end-to-end software development lifecycle (SDLC) autonomy. It operates as a master coordinator that determines project context, dynamically coordinates specialized sub-skills, dispatches parallel subagents, manages cognitive token load, and guarantees production-grade reliability via automated feedback loops.

---

## 🧭 Operational Modes

The GodSkill automatically shifts its cognitive approach based on the phase of the task:

1. **`Orchestrate` (Default)**: Active during initial planning, goal decomposition, and multi-agent coordination.
2. **`Build`**: Active during active code generation, file modification, and tool execution.
3. **`Diagnose`**: Triggered upon compiler, test, or runtime failures to trace issues.
4. **`Hardening`**: Active during security scanning, secrets verification, and OWASP compliance auditing.
5. **`Review`**: Self-evaluation mode to critique code changes before presenting them to the user.

---

## 🧭 Dynamic Context Discovery & Tech Stack Detection

Before executing any commands or editing files, the GodSkill analyzes the workspace directory structure to determine the ecosystem.

```mermaid
graph TD
    A[Start Workspace Discovery] --> B{Scan Root Files}
    B -->|package.json| C[Node.js / JS / TS]
    B -->|requirements.txt / pyproject.toml| D[Python Ecosystem]
    B -->|Cargo.toml| E[Rust Ecosystem]
    B -->|go.mod| F[Go Ecosystem]
    B -->|Gemfile| G[Ruby Ecosystem]
    C --> H[Extract DevDependencies & Frameworks]
    D --> I[Extract Virtualenv & Dependency Locks]
    E --> J[Scan Cargo Workspaces]
    F --> K[Determine Go Modules & Toolchains]
```

### 📋 Technical Detection Checklist
- **Node.js/TypeScript**: Check if NestJS, Next.js, Express, React, Vite, Tailwind CSS, or Prisma is used.
- **Python**: Check if FastAPI, Django, Flask, Pytest, SQLAlchemy, or Poetry is configured.
- **Docker / Kubernetes**: Check for `Dockerfile`, `docker-compose.yml`, `k8s/` manifests, or Helm charts.
- **CI/CD**: Check for `.github/workflows/`, `.gitlab-ci.yml`, or Azure Pipelines files.
- **Database**: Scan for SQL files, migrations, schema definitions, or ORM configs.

---

## 🗺️ Intelligent Skill Routing Table

Once the workspace domain is detected, the GodSkill routes specific sub-tasks to the specialized Aegis skills.

| Domain & Task | Targeted Skill | Trigger Command |
|---|---|---|
| Premium UI/UX, Typography, OKLCH, Motion | **aegis-tasarim** | `node tasarim/scripts/context.mjs` |
| REST/GraphQL/gRPC/tRPC API, Middleware, Queues | **aegis-backend** | `init-backend` / `add-api` |
| Schema Design, Indexing, Up/Down Zero-Downtime Migrations | **aegis-database** | `init-db` / `explain-query` |
| DDD Bounded Contexts, C4 Models, Monorepos, IaC | **aegis-architect** | `init-monorepo` / `gen-c4` |
| CI/CD, Docker, Kubernetes, Monitoring, Grafana, Alerting | **aegis-devops** | `init-pipeline` / `gen-dockerfile` |
| Stripe/PayPal Billing, Conversions, CRO, SaaS Metrics | **aegis-saas** | `init-billing` / `add-checkout` |
| EXPLAIN ANALYZE, Cache TTL, Bundle Size, Memory Leaks | **aegis-optimizer** | `audit-perf` / `optimize-queries` |
| Refactoring, Code Smells, Functional Patterns, ESLint/Prettier | **aegis-cleaner** | `audit-debt` / `refactor-fp` |
| OWASP Top 10 Security, Secrets, SAST Scans, CVE Auditing | **aegis-analyzer** | `scan-security` / `audit-codebase` |
| TDD Cycles (Red/Green/Refactor), Unit/E2E/Visual Tests | **aegis-test** | `tdd-red` / `gen-tests` / `run-e2e` |
| PR Code Review checklists, severity classifications | **aegis-reviewer** | `audit-pr` / `generate-feedback` |
| Mermaid Diagrams, README, changelogs, release notes | **aegis-summary** | `gen-docs` / `create-adr` |
| Native iOS (SwiftUI) & Android (Jetpack Compose), Cross-platform | **aegis-mobileapp** | `verify-mobile` / `init-mobile-env` |

---

## 👥 Multi-Agent Orchestration Patterns

For highly complex, multi-faceted tasks, the GodSkill functions as the central Orchestrator, spawning specialized subagents in three topologies:

### 1. Orchestrator-Worker Pattern
Ideal for large features. The Orchestrator plans, delegates discrete tasks (e.g., database schema vs. API controller) to specialized agents, and merges the results.

```mermaid
graph TD
    A[GodSkill Orchestrator] -->|Decompose & Delegate| B(Worker 1: Database)
    A -->|Decompose & Delegate| C(Worker 2: Backend)
    A -->|Decompose & Delegate| D(Worker 3: Frontend)
    B -->|Output Schema| E[Handoff Merging]
    C -->|Output Controller| E
    D -->|Output UI Component| E
    E --> F{Quality Gate Evaluation}
    F -->|Pass| G[Done]
    F -->|Fail| A
```

### 📄 Python Multi-Agent Task Dispatcher (Example)
```python
import subprocess
import json
from concurrent.futures import ThreadPoolExecutor

class AgentDispatcher:
    def __init__(self, workspace):
        self.workspace = workspace
        self.results = {}

    def run_subagent(self, agent_name, prompt):
        print(f"[Dispatcher] Spawning subagent: {agent_name}...")
        # Simulating subagent invocation through terminal command
        cmd = f"antigravity run-agent --name {agent_name} --prompt \"{prompt}\" --cwd {self.workspace}"
        proc = subprocess.run(cmd, shell=True, capture_output=True, text=True)
        if proc.returncode == 0:
            return json.loads(proc.stdout)
        else:
            raise Exception(f"Subagent {agent_name} failed: {proc.stderr}")

    def execute_dag(self, tasks):
        with ThreadPoolExecutor(max_workers=3) as executor:
            futures = {executor.submit(self.run_subagent, t["agent"], t["prompt"]): t["name"] for t in tasks}
            for future in futures:
                name = futures[future]
                try:
                    self.results[name] = future.result()
                except Exception as e:
                    print(f"[Error] Task {name} failed: {e}")
        return self.results
```

---

## 🧠 Context Engineering & Cognitive Load Optimization

To prevent context bloat and token exhaustion, the GodSkill enforces progressive information disclosure.

- **Selective Read**: Never read entire codebases. Use targeted tools like `grep_search` and `view_file` with precise line numbers.
- **Context Squeezing**: Keep logs and command output dense. Use structured, compressed formats (like caveman format) for intermediate outputs.
- **Subagent Context Isolation**: When spawning subagents, pass ONLY the necessary specifications and relevant files. Never leak the full main thread transcript to the workers.

---

## 🚧 Enforcing Quality Gates

No implementation is considered complete without passing through the four Aegis Quality Gates.

```
                  QUALITY GATE PIPELINE
                  
  [ Code Output ] ──> [ Gate 1: Security ] ──> [ Gate 2: Compilation/Lint ]
                                                        │
  [ Verification] <── [ Gate 4: Test Pass ] <── [ Gate 3: Architecture ]
```

1. **Gate 1: Security (aegis-analyzer)**: Ensure no hardcoded secrets, no SQL injections, and zero OWASP vulnerabilities.
2. **Gate 2: Compilation & Linting (aegis-cleaner)**: Run standard compiler checks, ESLint, and TypeScript strict checks.
3. **Gate 3: Architecture (aegis-architect)**: Ensure strict boundary enforcement (e.g., controllers do not access the database directly; aggregates only modified through repositories).
4. **Gate 4: Testing (aegis-test)**: Enforce TDD standards. Ensure all unit and integration tests pass, and code coverage does not drop.

---

## 🚫 Orchestrator Anti-Patterns to Avoid

- **Full Workspace Leaks**: Passing the entire repository context to a subagent when they only need to modify one file.
- **Prompt Blending**: Mixing user query instructions with system-level engineering rules, causing instruction drift.
- **Infinite Loop Chains**: Allowing workers to call other workers without depth-limits, creating recursive token loops.
- **Unverified Merging**: Blindly applying a subagent's output without running Gate 2 (Compilation) and Gate 4 (Testing) on the diff.

## 🌐 Genişletilmiş Yönlendirme — Ekosistem Yetenekleri

Ek Aegis uzmanlık becerilerini görev tipine göre yönlendirin:

| Görev | Beceri |
|---|---|
| Gömülü firmware, Arduino/ESP32, pin/board sorunları | `aegis-arduino` |
| Pentest, RE, CTF, malware, OSINT, mobil/cloud güvenliği | `aegis-cybersec` |
| Oyun, level, oynanış, engine (Godot/Unity/Unreal) | `aegis-gamedev` |
| VMware Workstation Pro, vmrest/vmrun/OVF ve VM filosu | `aegis-vmware` |
| Paralel çoklu ajan, worktree, dosya sahipliği | `aegis-swarm` |
| Ajan bellek, prompt, CDP tarayıcı | `aegis-agent` |
| Benchmark / pass@k değerlendirme | `aegis-eval` |
| LLM sağlayıcı, maliyet, yönlendirme | `aegis-provider` |
| Kendi kaynak kodunu kontrollü evrimle geliştirme | `aegis-selfdev` |
| Çok repolu workspace işlemleri | `aegis-workspace` |
| Fleet kurulum / MCP / skill senkronu | `aegis-installer` |
| Projeye göre beceri keşfi | `aegis-skillfind` |
| DevSecOps / FinOps guardrail | `aegisops-ai` |

### Yeni ekosistem kısayolları

| İhtiyaç | Beceri |
|---|---|
| Kod tabanı bilgi grafiği | `understand`, `graphify` |
| Büyük log/JSON/bağlam sıkıştırma | `headroom` |
| İki eksenli inceleme (Standart + Spec) | `code-review` |
| UI/stil craft | `design-taste-frontend`, `oil-ui`, `interface-design` |
| Diyagram | `archify`, `diagram-design` |
| PPTX sunum | `ppt-master` |
| Pazarlama planı | `marketing-plan` + ilgili `marketingskills` |
| Son 30 gün araştırması | `last30days` |

---

