---
name: aegis-mobileapp
description: "Aegis Mobile App Engineering Guide. Covers iOS native (SwiftUI/UIKit), Android native (Compose/XML), cross-platform architectures (Expo, React Native, Flutter), state management, native bridges, and mobile UI verification."
version: 2.1.0
author: aegisCode
triggers:
  - "mobile"
  - "ios"
  - "android"
  - "flutter"
  - "react-native"
  - "expo"
---

# 📱 Aegis Mobile App Engineering Kılavuzu (v2.0)

Bu beceri; iOS ve Android yerel (native) geliştirme, cross-platform (React Native/Expo, Flutter) uygulamaları, mobil güvenlik ve yerel cihaz entegrasyonu için oluşturulmuştur.

---

## 🏗️ Mobil Platformlar & Mimariler

- **iOS (SwiftUI)**: State/Binding veri akışını, declarative arayüz tasarımlarını ve CoreData/SwiftData entegrasyonunu en iyi pratiklerle uygulayın.
- **Android (Jetpack Compose)**: Unidirectional Data Flow (UDF) prensibini uygulayın. State yönetimini ViewModel üzerinden yapın.
- **Cross-Platform (Expo / React Native / Flutter)**: Performans kayıplarını en aza indirmek için gereksiz render işlemlerini engelleyin, native thread üzerindeki yükü azaltın.

---

## 🗄️ Offline-First & Veri Senkronizasyonu (Local Storage)

Mobil uygulamalar ağ bağlantısı olmadığında da sorunsuz çalışmalıdır.

- **Yerel Veritabanı**: SQLite, Realm veya WatermelonDB kullanarak verileri cihazda saklayın.
- **Senkronizasyon**: Ağ bağlantısı geldiğinde (sync queue) yereldeki değişiklikleri arka planda sunucuya aktarın ve çakışmaları (conflict resolution) yönetin.

#### 📄 Swift (SwiftUI) ile Local Model & SwiftData Örneği
```swift
import Foundation
import SwiftData

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var createdAt: Date
    
    init(title: String) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.createdAt = Date()
    }
}
```

---

## 🛡️ Mobil Güvenlik Standartları

- **Certificate Pinning**: Man-in-the-middle (MITM) saldırılarını engellemek için HTTP istemcisinde SSL sertifika doğrulamasını (pinning) zorunlu tutun.
- **Secure Storage**: Hassas verileri (şifre, token) iOS'ta `Keychain`, Android'de ise `EncryptedSharedPreferences` içinde saklayın.
- **WebView Güvenliği**: WebView içinde JavaScript execution izinlerini en aza indirin ve harici link yönlendirmelerini sıkı denetleyin.

## 📱 Güncel Mobil Beceriler

- **`animate-expo`**: React Native/Expo animasyonları, gesture, sheet, ekran geçişi, haptik.
- **`mobile-native`**: Web uygulamasını telefonda yerel hissettiren CSS/meta düzeltmeleri (hover, 100vh, zoom, safe-area).
- **`gestures`**: 1:1 parmak takibi, kesilebilir sürükleme/swipe.
- **`better-accessibility`**: Dokunma hedefleri, odak, ekran okuyucu.

**Kural**: Mobil davranışı masaüstü tarayıcıda varsaymayın; gerçek cihaz veya emülatörde doğrulayın (`artemis` MCP).

---

