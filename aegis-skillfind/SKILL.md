---
name: aegis-skillfind
description: "Aegis Project Skill Discovery Guide. Scans project structure (package.json, imports, folders) to automatically discover and recommend relevant Aegis skills for the current workspace."
version: 2.1.0
author: aegisCode
triggers:
  - "skillfind"
  - "discover-skills"
  - "detect-tech"
---

# 🔍 Aegis Project Skill Discovery Kılavuzu (v2.0)

Bu beceri; proje dizinindeki dosyaları, bağımlılıkları ve teknoloji yığınını tarayarak projenin hangi alanlarda uzmanlık gerektirdiğini otomatik tespit etmek ve ilgili Aegis becerilerini önermek/etkinleştirmek amacıyla oluşturulmuştur.

---

## 🔍 Teknoloji Tespiti & Eşleştirme Kuralları

Aşağıdaki eşleştirme mantığına göre projenizi analiz edin:

```
  PROJE DETAYLARI ──> [ package.json / requirements.txt ]
                               │
            ┌──────────────────┼──────────────────┐
            ▼                  ▼                  ▼
      [ react/vite ]     [ prisma/sql ]     [ .github/docker ]
            │                  │                  │
            ▼                  ▼                  ▼
     aegis-tasarim       aegis-database      aegis-devops
```

### 📦 Bağımlılık Eşleştirme Matrisi

| Algılanan Dosya / Kütüphane | İlgili Teknoloji | Aktifleşecek Beceri |
|---|---|---|
| `react`, `vue`, `svelte`, `next` | Frontend Frameworks | **aegis-tasarim**, **aegis-fullstackengineer** |
| `prisma`, `sequelize`, `typeorm`, `knex` | Node.js ORMs | **aegis-database** |
| `sqlalchemy`, `alembic`, `peewee` | Python Database Tools | **aegis-database** |
| `fastapi`, `django`, `flask` | Python Web Frameworks | **aegis-backend** |
| `nestjs`, `express`, `koa`, `hono` | Node.js Server Frameworks | **aegis-backend** |
| `docker-compose.yml`, `Dockerfile` | Containerization | **aegis-devops** |
| `terraform`, `.tf`, `Pulumi.yaml` | Infrastructure as Code | **aegis-devops**, **aegis-architect** |
| `@playwright/test`, `cypress` | E2E Testing Frameworks | **aegis-test** |
| `@stripe/stripe-js`, `stripe` | Payment Integration | **aegis-saas** |
| `DESIGN.md`, `components.json`, Tailwind token'ları | Tasarım sistemi | **aegis-tasarim**, `design-taste-frontend`, `oil-ui`, `interface-design` |
| `.ua/`, `knowledge-graph.json`, büyük monorepo | Kod tabanı grafiği | `understand`, `graphify` |
| `*.pptx`, `slides/`, `deck/`, sunum isteği | Sunum üretimi | `ppt-master` |
| `pricing`, `landing`, `campaign`, `seo` içerikleri | Pazarlama | `pricing`, `cro`, `copywriting`, `analytics` |
| `docs/architecture`, `*.mmd`, `diagrams/` | Diyagram | `archify`, `diagram-design` |
| `research/`, `papers/`, `notes/` | Araştırma | `research`, `last30days` |
| `cv/`, `resume/`, iş ilanı URL'si | Kariyer | `career-ops` |

| `nx.json`, `turbo.json` | Monorepo Orchestrators | **aegis-architect** |

---

## 💻 Keşif Betiği Örneği (Python)
Projenizin teknoloji yığınını otomatik tespit etmek için bu script'i terminalde çalıştırabilirsiniz:

```python
import os
import json

def discover_tech_stack(path="."):
    detected = []
    
    # 1. Package.json Kontrolü
    pkg_path = os.path.join(path, "package.json")
    if os.path.exists(pkg_path):
        detected.append("Node.js")
        with open(pkg_path, "r") as f:
            data = json.load(f)
            deps = {**data.get("dependencies", {}), **data.get("devDependencies", {})}
            if "react" in deps or "next" in deps:
                detected.append("React/Next.js")
            if "prisma" in deps:
                detected.append("Prisma ORM")
            if "typescript" in deps:
                detected.append("TypeScript")
                
    # 2. Python Kontrolü
    req_path = os.path.join(path, "requirements.txt")
    if os.path.exists(req_path) or os.path.exists(os.path.join(path, "pyproject.toml")):
        detected.append("Python Ecosystem")
        
    # 3. Docker Kontrolü
    if os.path.exists(os.path.join(path, "Dockerfile")):
        detected.append("Docker Container")
        
    print(f"Detected Stack: {', '.join(detected)}")
    return detected

if __name__ == "__main__":
    discover_tech_stack()
```
