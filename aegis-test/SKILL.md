---
name: aegis-test
description: "Aegis Quality Assurance & Test-Driven Development Guide. Focuses on TDD cycles (Red-Green-Refactor), unit test generation, Playwright integration, visual diff verification, and load testing (k6)."
version: 2.1.0
author: aegisCode
triggers:
  - "test"
  - "tdd"
  - "unit test"
  - "e2e"
  - "playwright"
  - "visual regression"
  - "qa"
  - "assertion"
---

# 🧪 Aegis Quality Assurance & TDD Kılavuzu (v2.0)

Bu beceri; Test Güdümlü Geliştirme (TDD) metodolojisini uygulamak, güvenilir birim (unit) testleri yazmak, Playwright ile uçtan uca (E2E) tarayıcı otomasyonu ve görsel regresyon testleri kurgulamak amacıyla oluşturulmuştur.

---

## 🔄 Test Güdümlü Geliştirme (TDD Workflow)

TDD, kodun kalitesini ve doğruluğunu en baştan garanti altına alan üç aşamalı bir döngüdür (Red-Green-Refactor):

```
  ┌──────┐        ┌────────┐        ┌──────────┐
  │ RED  │ ── ──> │ GREEN  │ ── ──> │ REFACTOR │
  │ Test │        │ Minimal│        │ Clean    │
  │ Fail │        │ Pass   │        │ Code     │
  └──────┘        └────────┘        └──────────┘
      ▲                                   │
      └───────────────────────────────────┘
```

1. **RED**: Kod yazılmadan önce, beklenen işlevselliği test eden ve **başarısız olan** (kırmızı) bir test yazın.
2. **GREEN**: Testin başarılı olmasını (yeşil) sağlayacak **en minimal** ve en basit kodu yazın.
3. **REFACTOR**: Yazdığınız kodu mimariye ve temiz kod standartlarına göre düzenleyin. Testlerin hala geçtiğini doğrulayın.

---

## 🧪 Birim Testleri (Unit Testing)

Birim testlerinde harici bağımlılıklar (veritabanı, API, dosya sistemi) mutlaka mock/stub kütüphaneleriyle izole edilmelidir.

### 📄 Jest ile TypeScript Unit Test Örneği
```typescript
import { Calculator } from './calculator';
import { CurrencyService } from './currency.service';

jest.mock('./currency.service'); // Bağımlılığı izole etme

describe('Calculator', () => {
  let calculator: Calculator;
  let mockCurrencyService: jest.Mocked<CurrencyService>;

  beforeEach(() => {
    mockCurrencyService = new CurrencyService() as any;
    calculator = new Calculator(mockCurrencyService);
  });

  it('should calculate total with converted currency exchange rates', async () => {
    // Bağımlılığın davranışını taklit etme (Mocking)
    mockCurrencyService.getRate.mockResolvedValue(32.5);

    const result = await calculator.calculateTotal(10, 'USD');
    
    expect(result).toBe(325);
    expect(mockCurrencyService.getRate).toHaveBeenCalledWith('USD');
  });

  it('should throw an error if currency rate is unavailable', async () => {
    mockCurrencyService.getRate.mockRejectedValue(new Error('Rate service down'));

    await expect(calculator.calculateTotal(10, 'USD')).rejects.toThrow('Rate service down');
  });
});
```

---

## 🎭 E2E Tarayıcı Otomasyonu (Playwright)

Kritik kullanıcı senaryolarını (Kayıt, Ödeme, Sepet) tarayıcı otomasyonu ile test edin. Bakımı kolaylaştırmak için `Page Object Model` (POM) desenini uygulayın.

### 📄 Playwright POM ve E2E Test Şablonu
```typescript
import { test, expect, Page } from '@playwright/test';

class LoginPage {
  constructor(private page: Page) {}

  async navigate() {
    await this.page.goto('/login');
  }

  async login(email: string, pass: string) {
    await this.page.fill('input[type="email"]', email);
    await this.page.fill('input[type="password"]', pass);
    await this.page.click('button[type="submit"]');
  }
}

test('should login and redirect to dashboard', async ({ page }) => {
  const loginPage = new LoginPage(page);
  await loginPage.navigate();
  await loginPage.login('user@example.com', 'password123');
  
  await expect(page).toHaveURL('/dashboard');
  await expect(page.locator('h1')).toHaveText('Welcome back!');
});
```

---

## 🚫 Testing Anti-Patterns (Avoid at all costs!)
- **Testing implementation details**: Kodun nasıl çalıştığını (iç değişkenleri) test etmek yerine ne çıktı verdiğini (davranışını) test edin.
- **Flaky Tests**: Bazen geçip bazen kalan kararsız testler yazmak. Testlerin zaman aşımları ve ağ gecikmelerinden bağımsız olmasını sağlayın.
- **No assertions**: Bir testin sadece hata vermeden çalışmasını kontrol edip (`expect` ifadesi olmadan) testi bitirmek.

## 🧪 Güncel Test Becerileri

- **`tdd`**: Red-green-refactor disiplini, entegrasyon testleri, küçük adımlar.
- **`test-value`**: Yavaş, flaky, tekrar eden veya kırılgan testleri ayıklar; test maliyeti/getirisi dengesi.
- **`code-review`**: Test değişikliklerini Standart + Spec ekseninde inceler.
- **`diagnosing-bugs`**: Test kırıldığında hipotez → kanıt döngüsüyle kök nedeni bulur.

**Kural**: Test sayısı değil, yakaladığı regresyon ve geri bildirim hızı ölçülür.

---

