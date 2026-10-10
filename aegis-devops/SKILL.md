---
name: aegis-devops
description: "Aegis CI/CD, Infrastructure, and Observability Guide. Provides comprehensive patterns for pipeline design, multi-stage containerization, Kubernetes configurations, GitOps orchestration, Infrastructure as Code, structured logging, distributed tracing, and FinOps budgeting."
version: 2.0.0
author: aegisCode
triggers:
  - "devops"
  - "ci"
  - "cd"
  - "pipeline"
  - "docker"
  - "kubernetes"
  - "k8s"
  - "terraform"
  - "observability"
  - "monitoring"
  - "grafana"
  - "prometheus"
---

# 🚀 Aegis CI/CD, Infrastructure & Observability Kılavuzu (v2.0)

Bu beceri; altyapıyı kod olarak yönetmek (IaC), güvenli ve hızlı CI/CD süreçleri tasarlamak, mikroservisleri konteynerleştirmek, orkestre etmek ve üretim ortamında tam gözlemlenebilirlik (observability) sağlamak amacıyla oluşturulmuştur.

---

## 🛠️ CI/CD Pipeline Tasarımı & Şablonları

Geliştirme süreçlerinde, kodun üretim ortamına güvenli geçişini sağlamak için aşağıdaki aşamaları barındıran boru hatları (pipelines) kurgulanmalıdır:

```
  ┌──────┐     ┌────────┐     ┌─────────┐     ┌─────────┐     ┌────────┐
  │ Lint │ ──> │  Unit  │ ──> │Security │ ──> │ Container│ ──> │ Deploy │
  │ Test │     │  Test  │     │  Scan   │     │  Build  │     │ Canary │
  └──────┘     └────────┘     └─────────┘     └─────────┘     └────────┘
```

### 📦 GitHub Actions Örneği: Production-Grade Node.js/TypeScript Pipeline
```yaml
name: Production CI/CD Pipeline

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: '20'
          cache: 'npm'
      - name: Install Dependencies
        run: npm ci
      - name: Lint & Format Checks
        run: npm run lint
      - name: Run Unit Tests
        run: npm run test:cov
      - name: Security Scan (Semgrep)
        uses: semgrep/semgrep-action@v1
        with:
          config: auto

  build-and-push:
    needs: validate
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Set up QEMU
        uses: docker/setup-qemu-action@v3
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3
      - name: Login to DockerHub
        uses: docker/login-action@v3
        with:
          username: ${{ secrets.DOCKERHUB_USERNAME }}
          password: ${{ secrets.DOCKERHUB_TOKEN }}
      - name: Build and Push Docker Image
        uses: docker/build-push-action@v5
        with:
          context: .
          push: true
          tags: myorg/myapp:${{ github.sha }},myorg/myapp:latest
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

---

## 🐳 Docker Konteyner Tasarımı (Multi-Stage Build)

Yalnızca hafif, güvenli ve optimize edilmiş multi-stage Docker build yapıları kurgulanmalıdır. Aşamalarda kaynak kod derlenir, çalışma zamanı (runtime) aşamasında ise derlenmiş kod minimalist bir taban imaja (Distroless veya Alpine) taşınır.

### 📄 Production Dockerfile Şablonu (NestJS/TypeScript)
```dockerfile
# Stage 1: Build
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build
RUN npm prune --production

# Stage 2: Runtime
FROM gcr.io/distroless/nodejs20-debian12 AS runner
WORKDIR /app
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
EXPOSE 3000
USER 10001
ENV NODE_ENV=production
CMD ["dist/main.js"]
```

---

## ☸️ Kubernetes Orkestrasyonu & GitOps

Mikroservislerin Kubernetes üzerinde ölçeklenebilir ve dayanıklı şekilde çalışması için gerekli bileşenler:

- **Deployment & Scaling**: `HorizontalPodAutoscaler` (HPA) ile CPU/Bellek limitlerine göre pod ölçeklendirme.
- **Tolerans & Sağlık**: `livenessProbe` ve `readinessProbe` ile pod sağlığını izleme.
- **GitOps (ArgoCD / Flux)**: Altyapıyı Git deposunda deklaratif olarak tutup Kubernetes kümesiyle otomatik senkronize etme.

### 📄 Kubernetes Manifest Şablonu
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp-deployment
  namespace: production
  labels:
    app: myapp
spec:
  replicas: 3
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
    spec:
      containers:
      - name: myapp
        image: myorg/myapp:latest
        ports:
        - containerPort: 3000
        resources:
          limits:
            cpu: "500m"
            memory: "512Mi"
          requests:
            cpu: "250m"
            memory: "256Mi"
        readinessProbe:
          httpGet:
            path: /health/readiness
            port: 3000
          initialDelaySeconds: 15
          periodSeconds: 10
        livenessProbe:
          httpGet:
            path: /health/liveness
            port: 3000
          initialDelaySeconds: 20
          periodSeconds: 15
```

---

## 🏗️ Altyapıyı Kod Olarak Yönetmek (Terraform/IaC)

Tüm bulut kaynakları (AWS, GCP, Azure) Terraform modülleri ile deklaratif olarak yönetilmelidir.

- **DRY (Don't Repeat Yourself)**: Tekrar eden kaynaklar için modüler yapılar kurgulanmalıdır.
- **State Locking**: Terraform state dosyası uzak bir depoda (AWS S3) saklanmalı ve çakışmaları önlemek için kilitlenmelidir (DynamoDB).

### 📄 Terraform AWS VPC & ECS Cluster Modülü
```hcl
terraform {
  backend "s3" {
    bucket         = "myorg-terraform-state"
    key            = "production/infrastructure.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
  }
}

module "vpc" {
  source = "terraform-aws-modules/vpc/aws"
  version = "5.5.0"

  name = "production-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-east-1a", "us-east-1b", "us-east-1c"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false
}
```

---

## 📊 Gözlemlenebilirlik (Observability & Monitoring)

Sistemlerin çalışma zamanı durumunu izlemek için üç ana sütun entegre edilmelidir:

### 1. Metrikler (Prometheus & Grafana)
Uygulama metriklerini (istek sayısı, hata oranları, gecikme süreleri) Prometheus formatında dışa aktarın (exporter) ve Grafana panelleriyle görselleştirin.

### 2. Loglama (Loki / ELK Stack)
JSON formatında yapılandırılmış loglar üretin ve merkezi log toplama araçlarına gönderin.

### 3. Dağıtık İzleme (Distributed Tracing - OpenTelemetry)
Mikroservisler arası istek akışlarını izlemek için OpenTelemetry standardını kullanarak her isteğe benzersiz bir `traceId` ve `spanId` atayın.

---

## 🚫 Devops Anti-Patterns (Avoid at all costs!)
- **Manual Infrastructure Changes**: Bulut konsolundan (AWS Console vb.) manuel olarak kaynak oluşturmak veya değiştirmek.
- **Fat Docker Images**: Docker imajlarına derleme bağımlılıklarını, gereksiz araçları ve işletim sistemi paketlerini dahil etmek.
- **Missing Resource Limits**: Kubernetes podlarına CPU ve Bellek limitleri (requests/limits) tanımlamamak.
- **Secrets in Git**: API anahtarları veya veritabanı şifrelerini Git depolarında saklamak.
