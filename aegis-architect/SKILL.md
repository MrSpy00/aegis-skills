---
name: aegis-architect
description: "Aegis System Architecture & Design Guide. Focuses on Domain-Driven Design (DDD), C4 Container mapping, microservices coordination, event-driven architectures, monorepo engineering (Turborepo/Nx), and Terraform IaC."
version: 2.1.0
author: aegisCode
triggers:
  - "architecture"
  - "system design"
  - "ddd"
  - "c4 model"
  - "microservices"
  - "monorepo"
  - "terraform"
  - "event driven"
---

# 📐 Aegis System Architecture & Design Kılavuzu (v2.0)

Bu beceri; karmaşık, ölçeklenebilir, hata toleransı yüksek (high availability) ve bakımı kolay dağıtık sistem mimarileri tasarlamak ve yapılandırmak amacıyla oluşturulmuştur.

---

## 🛠️ Alan Odaklı Tasarım (Domain-Driven Design - DDD)

DDD, karmaşık iş alanlarını (business domains) anlaşılır ve yönetilebilir yazılım sınırlarına bölmek için kullanılan en etkili metodolojidir.

### 1. Stratejik Tasarım (Strategic Design)
- **Subdomains**: İş alanını alt alanlara ayırın:
  - *Core Subdomain*: Şirketin asıl rekabet gücü ve fark yarattığı alan (örneğin e-ticarette fiyatlandırma motoru).
  - *Supporting Subdomain*: Core alanı destekleyen ancak tek başına fark yaratmayan alan (örneğin stok takip).
  - *Generic Subdomain*: Piyasadaki hazır çözümlerle değiştirilebilecek standart alanlar (örneğin fatura şablonu üretimi).
- **Bounded Context**: Her iş modelinin ve kavramın yalnızca kendi sınırları içerisinde geçerli ve tutarlı olduğu mantıksal sınırlar çizin.
- **Context Mapping**: Bounded Context'ler arasındaki ilişkileri (Shared Kernel, Customer-Supplier, Conformist, Anti-Corruption Layer) haritalandırın.

### 2. Taktiksel Tasarım (Tactical Patterns)
- **Aggregate**: Birlikte tutarlı olması gereken ve tek bir "Aggregate Root" üzerinden erişilen varlıklar grubu (Entity & Value Object).
- **Entity**: Benzersiz bir kimliği (Identity) olan ve zamanla durumu değişebilen nesneler.
- **Value Object**: Kimliği olmayan, sadece taşıdığı niteliklerle (Attributes) tanımlanan ve değiştirilemez (Immutable) nesneler (örneğin para birimi, adres).

#### 📄 TypeScript Aggregate & Value Object Örneği
```typescript
// Value Object (Immutable)
export class Money {
  constructor(public readonly amount: number, public readonly currency: string) {
    if (amount < 0) throw new Error("Amount cannot be negative");
  }

  public add(other: Money): Money {
    if (this.currency !== other.currency) throw new Error("Currencies must match");
    return new Money(this.amount + other.amount, this.currency);
  }
}

// Aggregate Root
export class Order {
  private items: OrderItem[] = [];
  
  constructor(
    public readonly id: string,
    private total: Money,
    private status: 'PENDING' | 'PAID' | 'SHIPPED'
  ) {}

  public addPayment(paymentAmount: Money): void {
    if (this.status !== 'PENDING') throw new Error("Order cannot accept payment in current state");
    // Aggregate içindeki durum tutarlılığını koruma
    this.status = 'PAID';
    this.registerDomainEvent(new OrderPaidEvent(this.id, paymentAmount));
  }
}
```

---

## 🗺️ C4 Model ile Mimari Görselleştirme

Sistem mimarisini farklı seviyelerde şemalandırmak için C4 modelini (Context, Container, Component, Code) kullanın.

### Container Seviyesi Mermaid Örneği
```mermaid
graph TD
    User([Web User]) -->|HTTPS| WebApp[Web Application - React]
    WebApp -->|JSON/HTTP| Gateway[API Gateway - NestJS]
    Gateway -->|gRPC| AuthSrv[Auth Service - Go]
    Gateway -->|gRPC| OrderSrv[Order Service - Node.js]
    OrderSrv -->|SQL| OrderDB[(Order DB - PostgreSQL)]
    OrderSrv -->|AMQP/Publish| MessageBus{RabbitMQ}
    MessageBus -->|AMQP/Subscribe| NotificationSrv[Notification Service - Python]
```

---

## ⚡ Event-Driven Architecture (EDA) & CQRS

- **Event Sourcing**: Sistem durumunu anlık saklamak yerine, durum değişikliklerini kronolojik bir olay günlüğü (event log) olarak saklayın.
- **CQRS**: Yazma (Command) veritabanı ile Okuma (Query) veritabanını ve modellerini ayırarak performansı maksimize edin.
- **Saga Pattern**: Dağıtık mikroservislerde veri tutarlılığını (eventual consistency) sağlamak için telafi edici işlemler (compensating transactions) içeren orkestrasyon veya koreografi tabanlı Saga süreçleri kurgulayın.

---

## 🚫 Mimari Anti-Patterns (Avoid at all costs!)
- **Distributed Monolith**: Mikroservislerin birbirine sıkı sıkıya (tightly coupled) bağlanması, bir servisin çökmesinin tüm sistemi durdurması.
- **Shared Database**: Birden fazla mikroservisin aynı veritabanı tablolarını doğrudan okuyup yazması (Servis sınırlarının ihlali).
- **Anemic Domain Model**: Business logic'in aggregate'ler yerine servis sınıflarında (spagetti kod şeklinde) toplanması.

## 🗺️ Güncel Mimari Görselleştirme ve Modelleme

- **`archify`**: Repo kanıtına dayalı C4/sequence/ERD/lifecycle diyagramları; mimari delta ve refactor kapsamı analizi.
- **`diagram-design`**: Sunum kalitesinde marka uyumlu mimari şemalar.
- **`understand`**: Kod tabanını bilgi grafiğine çevirip bağımlılık ve katman ilişkilerini görselleştirir.
- **`codebase-design`** ve **`domain-modeling`**: Derin modül arayüzleri, seam seçimi, GLOSSARY.md ve ADR disiplini.

**Kural**: Diyagramı elle çizmeden önce `archify` ile repository'den doğrulanmış taslak çıkarın; ardından `domain-modeling` ile sınırları netleştirin.

---

