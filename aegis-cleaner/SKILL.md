---
name: aegis-cleaner
description: "Aegis Code Refactoring & Tech Debt Mitigation Guide. Handles code smells, formatting standards, functional programming transformations (fp-ts pattern), dead code pruning, dependency audits, and codebase modernization."
version: 2.1.0
author: aegisCode
triggers:
  - "clean"
  - "refactor"
  - "lint"
  - "format"
  - "tech debt"
  - "code smells"
  - "prune"
---

# 🧹 Aegis Code Refactoring & Cleanup Kılavuzu (v2.0)

Bu beceri; spagetti kodları temizlemek, teknik borçları (tech debt) azaltmak, kod okunabilirliğini artırmak ve fonksiyonel programlama (FP) standartlarını uygulamak amacıyla oluşturulmuştur.

---

## 📐 Kod Kokuları & Refactoring (Eliminating Code Smells)

- **Single Responsibility Principle (SRP)**: Bir fonksiyon veya sınıf yalnızca tek bir iş yapmalıdır. 50 satırı geçen fonksiyonları daha küçük yardımcı fonksiyonlara bölün.
- **DRY (Don't Repeat Yourself)**: Tekrar eden mantıkları ortak helper veya utils sınıflarına taşıyın.
- **TypeScript Strict Mode**: Kod tabanında `strict` tip kontrollerini etkinleştirin, `any` kullanımını yasaklayın ve yerine `unknown` veya jenerik tipler (generics) kullanın.

---

## ⚡ Fonksiyonel Programlama ve Dönüşümler (FP Patterns)

İmperatif (nasıl yapılacağını söyleyen) kod bloklarını, deklaratif ve immutable (değiştirilemez) fonksiyonel yapılara dönüştürün.

- **Immutable Veri**: Durum (state) değişikliklerinde orijinal nesneyi modifiye etmek yerine, nesneyi kopyalayarak yeni durumlar üretin.
- **Piping & Composition**: İşlemleri zincirleme olarak `pipe` veya `flow` ile birleştirin.

#### 📄 JavaScript/TypeScript İmperatif vs. Fonksiyonel Karşılaştırma

##### ❌ Hatalı Yapı (Imperative & Mutable)
```typescript
interface User { id: string; active: boolean; score: number; }

function getActiveUsersAverageScore(users: User[]): number {
  let totalScore = 0;
  let count = 0;
  for (let i = 0; i < users.length; i++) {
    if (users[i].active) {
      totalScore += users[i].score;
      count++;
    }
  }
  return count === 0 ? 0 : totalScore / count;
}
```

#####  Güvenli Yapı (Functional & Immutable)
```typescript
import { pipe } from 'fp-ts/function';
import * as A from 'fp-ts/Array';

interface User { id: string; active: boolean; score: number; }

const getActiveUsersAverageScore = (users: User[]): number => {
  const activeUsers = pipe(
    users,
    A.filter((u) => u.active)
  );

  if (activeUsers.length === 0) return 0;

  const totalScore = activeUsers.reduce((sum, u) => sum + u.score, 0);
  return totalScore / activeUsers.length;
};
```

---

## 🧹 Ölü Kod Temizliği & Bağımlılık Denetimi

- **Kullanılmayan Kod**: Kullanılmayan import, dosya, sınıf ve değişkenleri temizleyin.
- **Bağımlılık Analizi**: `npm prune` ve `depcheck` kullanarak projedeki ölü paketleri kaldırın.
- **Güvenlik Yamaları**: `npm audit` komutuyla bağımlılıkları denetleyin ve açıkları yamalayın.

## 🧹 Güncel Sadeleştirme Becerileri

- **`simplify-codebase`**: Kanıta dayalı ölü kod, yinelenen durum, gereksiz katman ve aşırı mühendislik temizliği.
- **`codebase-design`**: Derin modül arayüzleri, seam seçimi, test edilebilirlik.
- **`improve-codebase-architecture`**: Mevcut yapıyı bozmadan kademeli iyileştirme.
- **`code-review`**: Temizlik diff'ini Standart + Spec ekseninde doğrular.

**Kural**: Sadeleştirme davranış değiştirmez; davranış değişikliği ayrı PR ve ayrı test gerektirir.

---

