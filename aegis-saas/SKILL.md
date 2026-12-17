---
name: aegis-saas
description: "Aegis SaaS Product Engineering Guide. Focuses on subscription billing (Stripe, PayPal), customer onboarding, conversion rate optimization (CRO), analytics event tracking, and core business metrics (MRR, LTV, CAC, Churn)."
version: 2.1.0
author: aegisCode
triggers:
  - "saas"
  - "billing"
  - "stripe"
  - "subscription"
  - "onboarding"
  - "cro"
  - "conversion"
  - "analytics"
---

# 💳 Aegis SaaS Product Engineering Kılavuzu (v2.0)

Bu beceri; abonelik sistemleri, Stripe entegrasyonu, kullanıcı onboarding süreçleri, dönüşüm oranı optimizasyonu (CRO) ve SaaS metriklerinin takibi için oluşturulmuştur.

---

## 🪙 Ödeme Altyapısı (Stripe Billing Integration)

Abonelik sistemlerinde veri tutarlılığı ve güvenlik en üst düzeyde olmalıdır.

- **Webhook Signature Verification**: Stripe'tan gelen tüm webhook isteklerini imza doğrulaması ile kontrol edin.
- **Idempotency**: Mükerrer ödemeleri veya üyelik işlemlerini önlemek için `Idempotency-Key` başlıklarını (header) aktif kullanın.

#### 📄 Stripe Webhook Alıcısı & İmza Doğrulaması Örneği
```typescript
import express from 'express';
import Stripe from 'stripe';

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY!, { apiVersion: '2023-10-16' });
const router = express.Router();

router.post('/webhook', express.raw({ type: 'application/json' }), async (req, res) => {
  const sig = req.headers['stripe-signature']!;
  let event: Stripe.Event;

  try {
    // Güvenlik doğrulaması
    event = stripe.webhooks.constructEvent(req.body, sig, process.env.STRIPE_WEBHOOK_SECRET!);
  } catch (err: any) {
    return res.status(400).send(`Webhook Error: ${err.message}`);
  }

  // Idempotent İşleme: Event ID kontrolü yapılmalıdır
  if (await isEventProcessed(event.id)) {
    return res.status(200).json({ received: true });
  }

  switch (event.type) {
    case 'customer.subscription.updated':
      const subscription = event.data.object as Stripe.Subscription;
      await syncSubscriptionStatus(subscription);
      break;
    default:
      console.log(`Unhandled event type ${event.type}`);
  }

  await markEventAsProcessed(event.id);
  res.json({ received: true });
});
```

---

## 📈 Kullanıcı Onboarding & CRO

- **Sürtünmesiz Kayıt (Frictionless Onboarding)**: Kullanıcıdan ilk adımda çok fazla bilgi istemekten kaçının. Kayıt sonrası boş durumları (empty states) rehberlerle doldurun.
- **Progressive Gating**: Özellikleri kullanıcının ilerlemesine göre kademeli olarak açın.
- **CTA & Popup Optimizasyonu**: Exit-intent veya belirli bir derinliğe (scroll depth) göre tetiklenen modal yapıları kurun.

---

## 📊 SaaS Metrikleri (Formüller)

- **MRR (Monthly Recurring Revenue)**: `Aylık Aktif Kullanıcı Sayısı * Ortalama Abonelik Ücreti`.
- **LTV (Lifetime Value)**: `Müşteri Başına Ortalama Gelir / Churn Oranı`.
- **CAC (Customer Acquisition Cost)**: `Toplam Pazarlama Maliyeti / Edinilen Yeni Müşteri Sayısı`.
- **Churn Rate**: `Oturum Sürecinde Kaybedilen Müşteri Sayısı / Başlangıçtaki Toplam Müşteri Sayısı`.

## 📈 Güncel Pazarlama ve Büyüme Becerileri (53 beceri)

- **Fiyatlama ve teklif:** `pricing`, `offers`, `paywalls`
- **Dönüşüm:** `cro`, `signup`, `onboarding`, `popups`
- **Talep ve içerik:** `copywriting`, `copy-editing`, `content-strategy`, `social`, `emails`
- **Ölçüm:** `analytics`, `attribution`, `ab-testing`, `conversion-tracking`
- **Büyüme:** `launch`, `referrals`, `churn-prevention`, `marketing-plan`, `marketing-loops`

**Kural**: Sayı uydurmayın; erişilemeyen veriyi `MISSING` olarak işaretleyin. Fiyat/plan değişikliğinde önce `pricing`, sonra `cro` ve `paywalls` sırasını izleyin.

---

