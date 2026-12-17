---
name: aegis-fullstackengineer
description: "Aegis Full-Stack Engineering Guide. Integrates frontend styling/layout (aegis-tasarim) with backend processing (aegis-backend) for unified feature development, routing, state synchronization, and mock integration."
version: 2.1.0
author: aegisCode
triggers:
  - "fullstack"
  - "frontend-backend"
  - "integration"
  - "routing"
  - "state-sync"
---

# 🔗 Aegis Full-Stack Engineering Kılavuzu (v2.0)

Bu beceri; ön yüz (frontend) ile arka yüzü (backend) pürüzsüz bir şekilde birleştirmek, durum senkronizasyonunu (state sync) yönetmek, uçtan uca tip güvenliği sağlamak ve entegrasyon testleri kurgulamak amacıyla oluşturulmuştur.

---

## 🔄 Durum Senkronizasyonu & Veri Çekme (State Sync)

- **TanStack Query (React Query)**: İstemcideki verileri yönetmek, önbelleklemek, otomatik yenilemek (refetch) ve mutasyon (mutation) işlemlerini yönetmek için TanStack Query kullanın.
- **Uçtan Uca Tip Güvenliği**: Backend şemalarının (`Zod`/`tRPC`) frontend tarafındaki veri girişleri ve form alanlarıyla doğrudan tip seviyesinde eşleştiğinden emin olun.

#### 📄 TanStack Query ile Veri Çekme & Mutasyon Örneği
```typescript
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';

interface User { id: string; name: string; }

// Veri Çekme (Query)
export function useUsers() {
  return useQuery<User[]>({
    queryKey: ['users'],
    queryFn: () => fetch('/api/v1/users').then(res => res.json())
  });
}

// Veri Yazma/Güncelleme (Mutation)
export function useCreateUser() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (newUser: { name: string }) => 
      fetch('/api/v1/users', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(newUser)
      }).then(res => res.json()),
    onSuccess: () => {
      // Başarılı işlem sonrası cache geçersiz kılma (refetch tetikler)
      queryClient.invalidateQueries({ queryKey: ['users'] });
    }
  });
}
```

---

## 🚫 Fullstack Anti-Patterns (Avoid at all costs!)
- **Duplicated validation**: Backend doğrulamalarını frontend üzerinde birebir kopyalayıp senkronizasyon dışı bırakmak (Ortak şemalar kullanılmalıdır).
- **Direct database access from frontend**: Güvenlik duvarı olmadan ön yüzden veritabanı sorguları çalıştırmaya çalışmak.
- **Unmanaged loading states**: API çağrıları esnasında arayüzde yükleniyor (loading) veya hata (error) durumlarını yönetmemek.

## 🎨 Güncel UI ve İnceleme Zinciri

- **UI üretimi:** `design-taste-frontend` (landing/pazarlama), `oil-ui` ve `interface-design` (ürün ekranları)
- **Tasarım token'ları:** `dembrandt` / `extract-design`
- **Kalite:** `code-review` (Standart + Spec), `karpathy-guidelines`, `headroom` (büyük çıktı sıkıştırma)
- **E2E doğrulama:** Playwright MCP + `aegis-test`

**Kural**: Frontend ve backend'i aynı sözleşme (şema/tip) üzerinden bağlayın; UI kararlarını DESIGN.md'ye yazmadan çoğaltmayın.

---

