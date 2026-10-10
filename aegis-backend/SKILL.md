---
name: aegis-backend
description: "Aegis Premium Backend Engineering Guide. Covers scalable API design (REST, GraphQL, gRPC, tRPC), async workflows, dependency injection, strict typed error handling (Either/TaskEither), security, rate-limiting, and middleware patterns."
version: 2.0.0
author: aegisCode
triggers:
  - "backend"
  - "api"
  - "router"
  - "controller"
  - "middleware"
  - "rate limit"
  - "webhook"
  - "graphql"
  - "grpc"
  - "trpc"
---

# ⚙️ Aegis Premium Backend Engineering Kılavuzu (v2.0)

Bu beceri; yüksek ölçeklenebilirlik, üstün performans ve dayanıklılık sunan üretime hazır arka uç (backend) mimarileri tasarlamak ve yazmak için oluşturulmuştur.

---

## 🛠️ API Standartları (REST, GraphQL, gRPC, tRPC)

API tasarımlarında aşağıdaki prensiplere uyulmalıdır:

- **REST API**: Semantik HTTP metotları (`GET`, `POST`, `PUT`, `DELETE`, `PATCH`) ve doğru HTTP durum kodları kullanılmalıdır. API her zaman sürümle (örn: `/api/v1/users`).
- **tRPC / GraphQL**: Monorepo ve TypeScript tabanlı projelerde uçtan uca tip güvenliği (typesafe) için tRPC, geniş veri grafiği sorguları için GraphQL tercih edilmelidir.
- **gRPC**: Mikroservisler arası yüksek performanslı, düşük gecikmeli iç iletişim için protobuf tabanlı gRPC kullanılmalıdır.

---

## 🛡️ Kimlik Doğrulama & Yetkilendirme (Auth)

### 📄 Express.js + JWT Doğrulama Middleware Örneği
```typescript
import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';

export interface AuthenticatedRequest extends Request {
  user?: {
    id: string;
    role: string;
  };
}

export function authenticateToken(req: AuthenticatedRequest, res: Response, next: NextFunction) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ error: "Access token required" });
  }

  jwt.verify(token, process.env.JWT_ACCESS_SECRET!, (err, decoded: any) => {
    if (err) {
      return res.status(403).json({ error: "Invalid or expired token" });
    }
    req.user = {
      id: decoded.sub,
      role: decoded.role
    };
    next();
  });
}
```

---

## 🛑 Fonksiyonel Hata Yönetimi (Typesafe Error Handling)

İstisnaları (exception) doğrudan fırlatıp (`throw`) uygulamanın çökmesine veya belirsiz durumlara girmesine neden olmak yerine, hataları veri tipi olarak ele alan `Either` (`Left` / `Right`) veya `TaskEither` yapılarını tercih edin.

### 📄 TypeScript `Either` Yapısı ve API Kullanım Örneği
```typescript
import { Either, left, right } from './either'; // Basit Either implementasyonu

export type DomainError = 
  | { type: 'USER_NOT_FOUND'; message: string }
  | { type: 'INVALID_CREDENTIALS'; message: string };

export async function loginUser(email: string, pass: string): Promise<Either<DomainError, { token: string }>> {
  const user = await db.findUserByEmail(email);
  if (!user) {
    return left({ type: 'USER_NOT_FOUND', message: `User with email ${email} not found` });
  }
  
  const isValid = await bcrypt.compare(pass, user.passwordHash);
  if (!isValid) {
    return left({ type: 'INVALID_CREDENTIALS', message: 'Password does not match' });
  }

  const token = jwt.sign({ userId: user.id }, process.env.JWT_SECRET!, { expiresIn: '1h' });
  return right({ token });
}

// Controller Katmanı Kullanımı
app.post('/login', async (req, res) => {
  const result = await loginUser(req.body.email, req.body.password);
  
  if (result.isLeft()) {
    const err = result.value;
    switch (err.type) {
      case 'USER_NOT_FOUND': return res.status(404).json({ error: err.message });
      case 'INVALID_CREDENTIALS': return res.status(401).json({ error: err.message });
      default: return res.status(500).json({ error: 'Internal Server Error' });
    }
  }

  return res.status(200).json(result.value);
});
```

---

## ⏱️ Hız Sınırlama (Rate-Limiting)

Sistem kaynaklarını ve API uç noktalarını aşırı yüklenmelerden korumak için hız sınırlama kurgulanmalıdır.

### 📄 Redis Tabanlı Sliding Window Hız Sınırlama Middleware Örneği
```typescript
import Redis from 'ioredis';

const redis = new Redis();

export async function rateLimiter(req: any, res: any, next: any) {
  const ip = req.ip;
  const key = `rate-limit:${ip}`;
  const now = Date.now();
  const windowMs = 60000; // 1 dakika
  const maxLimit = 100;

  // Eski istekleri temizle ve yeni isteği ekle
  const tx = redis.multi();
  tx.zremrangebyscore(key, 0, now - windowMs);
  tx.zadd(key, now, now.toString());
  tx.zcard(key);
  tx.expire(key, Math.ceil(windowMs / 1000));
  
  const results = await tx.exec();
  const requestCount = results?.[2]?.[1] as number;

  if (requestCount > maxLimit) {
    return res.status(429).json({ error: "Too Many Requests. Please try again later." });
  }
  next();
}
```

---

## 🚫 Backend Anti-Patterns (Avoid at all costs!)
- **Exception swallowing**: try-catch bloklarında hataları loglamadan veya yönetmeden yutmak.
- **Synchronous long-running tasks**: HTTP istek akışı esnasında e-posta göndermek veya ağır raporlar oluşturmak (Kuyruk sistemleri kullanılmalıdır).
- **Unvalidated inputs**: Kullanıcı girdilerini doğrulamadan SQL veya sistem komutlarına parametre olarak geçmek.
