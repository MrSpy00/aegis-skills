---
name: aegis-tasarim
description: "Aegis Premium Tasarım ve Arayüz Geliştirme Kılavuzu. Distinctive production-grade frontend design, visual identity, UI/UX refinement, and Kyle Zantos' motion principles. Operates custom subcommands (craft, shape, critique, audit, polish, animate, live, etc.) for high-craft UI iteration."
version: 2.1.0
author: aegisCode
triggers:
  - "tasarim"
  - "ui"
  - "ux"
  - "css"
  - "animation"
  - "style"
  - "3d"
  - "webgl"
  - "three.js"
  - "motion"
  - "framer-motion"
  - "animejs"
  - "scroll"
  - "gsap"
---

# 🎨 Aegis Premium Tasarım & Arayüz Geliştirme Kılavuzu (v2.0)

Bu beceri, sıradan ve şablonlaşmış "yapay zeka tasarımı" (AI slop) görünümünden uzak, özgün, yüksek zanaat ve marka kimliği taşıyan arayüzler tasarlamak ve bunları üretime hazır mükemmel kod kalitesiyle hayata geçirmek için oluşturulmuştur.

---

## 🎨 Temel Tasarım Kuralları (Core Design Guidelines)

### 1. Tipografi (Typography)
- **Yazı Tipi Tercihi**: AI-varsayılanı olan Inter veya sistem yazı tiplerinden (Arial/Calibri) kaçının. 1 adet özgün ve çarpıcı Display (başlık) fontu ile 1 adet okunaklı ve dengeli Body (gövde) fontu seçin.
- **Satır Uzunluğu**: Gövde metinlerinde satır genişliğini 65–75ch (karakter) arasında sınırlandırın.
- **Metin Harf Boşlukları (Display Letter-spacing)**: Büyük başlıklarda harf boşluğunu `-0.04em` altına indirmeyin. Harflerin birbirine yapışması amatör bir yapay zeka çıktısı izlenimi verir.
- **Metin Sarma (Text Wrapping)**: Başlıklarda dengeli dağılım için `text-wrap: balance`, uzun paragraflarda yetim kelimeleri önlemek için `text-wrap: pretty` kullanın.

### 2. Renk ve Tema (Color & Theming)
- **OKLCH Formatı**: Renk tanımlamalarınızı modern CSS OKLCH formatında yapın.
- **Doygunluk ve Doğallık**: Nötr renklere marka rengine uygun `%0.5 - %1.5` oranında doygunluk ekleyin. 
- **AI Varsayılanlarından Kaçının**: Yapay zeka varsayılanı haline gelen sıcak krem, bej, kemik veya kum rengi (`--paper`, `--cream`, `--sand`) gövde arka planlarından kaçının. Arka planı marka rengiyle veya nötr tonlarla özelleştirin.

### 3. Kompozisyon ve Yerleşim (Layout & Spatial Composition)
- **Asimetri ve Boşluk**: Izgaraları (grid) bilerek kırın. Asimetri, elemanların üst üste binmesi (overlap) ve negatif alanları aktif bir tasarım elemanı olarak kullanın.
- **Kart Çılgınlığına Son Verin**: Bilgileri sürekli kartlar içine hapsetmeyin. İç içe geçmiş kartlar (nested cards) kesinlikle yasaktır.
- **Z-Index Ölçeği**: Rastgele 9999 değerleri vermek yerine semantik bir ölçek kullanın (`dropdown` → `sticky` → `backdrop` → `modal` → `toast` → `tooltip`).

---

## ⚡ Kyle Zantos Hareket ve Animasyon İlkeleri (Motion Principles)

Tasarımda animasyon bir süs değil, işlevsel bir kılavuzdur.

### Emil Kowalski İlkeleri (Restraint & Speed)
- Sadelik, yüksek hız ve amaca yönelik hareket. İş odaklı üretkenlik araçları (Linear, Raycast) için birincil tercihtir. Süreler < 300ms (180ms ideal).

### Frekans Geçidi (The Frequency Gate)
- **Çok Sık (Günde 100+ kez) veya Klavye Tetiklemeli**: Asla animasyon kullanmayın, geçişler anlık (instant) olmalıdır.
- **Nadir (Aylık/İlk Kurulum)**: Dikkat çekici, premium ve etkileyici animasyonlar serbesttir.

### Erişilebilirlik (Accessibility)
- Vestibüler hassasiyetleri olan kullanıcılar için `@media (prefers-reduced-motion: reduce)` kuralını her animasyonda uygulayın. Alternatif olarak anlık geçiş (instant transition) sunun.

---

## 🚫 Kesin Yasaklar ve AI-Slop Kontrolleri (Absolute Bans)
1. **Side-stripes**: Kart veya uyarılarda sol/sağ kenara konan 1px'den kalın renkli vurgu çizgileri.
2. **Gradient Text**: Metinlerin arkasına koyulan ve `background-clip: text` ile maskelenen parlak degradeler.
3. **Rastgele Glassmorphism**: Arka plan bulanıklıklarının (backdrop-filter) amansız kullanımı.
4. **Hero-Metric Cliché**: Büyük rakam, altında küçük açıklama metni ve degrade detaylı SaaS istatistik şablonu.
5. **Kicker/Eyebrow Spam**: Her başlığın üstüne konan küçük, büyük harfli ve geniş boşluklu ("ABOUT", "PROCESS") üst başlıklar.
6. **Roundness Aşırılığı**: Kartlarda ve büyük giriş alanlarında `border-radius: 32px+` gibi aşırı yuvarlatılmış köşeler. Kartlar için ideal sınır 12-16px'dir.
7. **Ghost-card**: Aynı eleman üzerinde hem belirgin 1px kenarlık (border) hem de geniş yumuşak gölge (`box-shadow` >= 16px blur) bulunması. Birini seçin, ikisini birden kullanmayın.

---

## 🧊 3D / WebGL Entegrasyon Rehberi

WebGL tabanlı görseller eklerken aşağıdaki kütüphaneleri kullanın. Amaç gösteriş değil, marka kimliğini güçlendiren kontrollü 3D varlıklardır.

### Three.js / React Three Fiber (R3F)
- **Three.js** (r170+): Düşük seviyeli WebGL render, direkt BufferGeometry kontrolü.
- **@react-three/fiber** (v8.x): React deklaratif 3D sahne ağacı, `Canvas` bileşeni, `useFrame` hook.
- **@react-three/drei**: Hazır yardıcılar (OrbitControls, Environment, Text, Float, MeshTransmissionMaterial).
- **@react-three/postprocessing**: Bloom, DepthOfField, Noise efektleri.
- **eagerR3F**: Next.js App Router'da R3F bileşenlerini client tarafında import etmek için `fiben` paketi (dynamic import yerine bundle-friendly wrapper).

### Ogl (v1.0.11)
- Sıfır bağımlılık, minimal WebGL kütüphanesi (4.5K stars). Three.js benzeri API, küçük bundle.
- Projede sadece temel WebGL (geometri, shader, matris) gerekiyorsa Three.js yerine Ogl tercih edin.

### tsParticles
- Partikül efektleri için `@tsparticles/react` + `@tsparticles/slim`.
- `<Particles>` bileşeni ile React'e gömülür. Performans için canvas modu kullanın, DOM modundan kaçının.

### Vanta.js
- 12+ hazır 3D arkaplan efekti (Waves, Birds, Fog, Stars, Globe). Three.js veya p5.js üzerinde çalışır.
- Mouse/touch etkileşimi var, ~120kb boyut. Arkaplan katmanı olarak kullanın, ön plan içeriğiyle çakışmayı önlemek için `z-index: -1` ile yerleştirin.

### Anime.js (v4.5+)
- Hafif animasyon motoru. ES modül, Three.js adapter ile birlikte gelir.
- Timeline, SVG morfing, keyframe, stagger desteği. Three.js sahnesindeki objeleri animasyona bağlamak için kullanılabilir.

---

## 📜 Scroll & Animasyon Framework Karşılaştırması

| Framework | Sürüm | Boyut | Scroll Tetikleme | Ana Kullanım | Not |
|-----------|-------|-------|-----------------|-------------|-----|
| **GSAP ScrollTrigger** | 4.0 (2026) | ~30kB gzip | ✅ Scroll-driven timeline | Premium marka animasyonları | Mobil iyileştirmeleri eklendi; ScrollSmoother ile smooth scroll |
| **Motion (Framer Motion)** | v12.40+ | ~20kB | ✅ `useInView`, `whileInView` | React animasyonları | `path` option, `arc()`, axis-locked layout; CSS animation mount/unmount |
| **Anime.js** | v4.5+ | ~15kB | ❌ (harici scroll listener) | Hafif/bağımsız animasyon | Three.js adapter; SVG morfing; ES modül |
| **Locomotive Scroll** | v5.0.1 | 9.4kB | ✅ Lenis-based smooth scroll | Parallax + smooth scroll | TypeScript first; Intersection Observers; built-in Lenis |
| **ScrollReveal** | v4.0.9 | ~8kB | ✅ IntersectionObserver | Basit scroll reveal | 2021'den beri güncellenmedi; singleton pattern |
| **CSS scroll-driven** | Native | 0kB | ✅ `animation-timeline: scroll()` | En hafif scroll animasyonu | Chrome 115+, Safari 17.4+; view-timename ile |
| **View Transitions API** | Native | 0kB | ✅ cross-document (MPA) | Sayfa geçişleri/animate | Chrome 126+ cross-document; SPA tüm modern tar. |

**Seçim Kılavuzu**:
- **React projesi**: Motion (Framer Motion) — `useInView` + `whileInView` ile scroll animasyonu.
- **Premium/büyük marka**: GSAP ScrollTrigger — ScrollSmoother, timeline chain, batch kontrol.
- **Hafif/bağımsız**: Anime.js v4.5+ — Three.js adapter ile 3D uyumu.
- **Smooth scroll + parallax**: Locomotive Scroll v5.0 (Lenis tabanlı, 9.4kB).
- **Sıfır bundle**: CSS scroll-driven animations (`scroll-timeline`, `view-timeline`).
- **Sayfa geçişleri**: View Transitions API (cross-document MPA veya SPA).

---

## 🧩 UI Component Kütüphaneleri Referansı

Aşağıdaki kütüphaneler özgün ve premium UI parçaları oluşturmak için kullanılabilir. Hepsi shadcn/ui CLI ile veya kopyala-yapıştır modeliyle entegre olur.

| Kütüphane | Bileşen Sayısı | Lisans | Entegrasyon | Motor |
|-----------|---------------|--------|------------|-------|
| **Aceternity UI** | 200+ | MIT | shadcn CLI 3.0 | Framer Motion + Tailwind |
| **Magic UI** | 150+ | MIT | Copy-paste | Motion + Tailwind |
| **React Bits** | 110+ | MIT | 4 variant (JS/TS + CSS/TW) | WAAPI (Web Animations API) |
| **Animata** | 154+ | MIT | shadcn registry (copy-paste) | CSS + Tailwind |
| **shadcn/ui** (2026) | 60+ | MIT | `npx shadcn@latest add` | Radix UI + Tailwind CSS |
| **Motion Primitives** | 50+ | MIT | Copy-paste | Motion (Framer) + Radix |

### shadcn/ui 2026 Yenilikleri
- **Rhea Stili** (Mayıs 2026): Compact Luma — `npx shadcn@latest init --preset rhea`
- **Component Composition Docs** (Nisan 2026): `npx shadcn@latest docs <component>` ile CLI üzerinden erişim
- **5 Görsel Stil**: Vega (default), Nova, Maia, Lyra, Mira
- **`rounded-xl`**: Varsayılan border-radius standartlaştırıldı
- **MCP Server**: shadcn/ui bileşenlerini AI asistanından yönetme desteği

### Animasyonlu Bileşenlerde Dikkat
- Motion Primitives'de **CSS animation mount/unmount** desteği var; JS animasyonu için `forceMount` prop kullanın.
- WAAPI tabanlı kütüphaneler (React Bits) daha hafiftir ancak timeline kontrolü sınırlıdır.
- Framer Motion / Motion tabanlı kütüphaneler daha zengin gesture ve layout animation sunar.

---

## 💡 İlham & Kaynaklar

Premium UI referansı ve görsel ilham kaynakları:

- **Codrops** (tympanus.net/codrops): Küratörlü CSS/JS efektleri, blueprint'ler, endüstri standardı referans.
- **Awwwards** (awwwards.com): Jüri değerlendirmeli en iyi web tasarımları; trend analizi için.
- **CodePen** (codepen.io): Küçük demo ve prototipler; GSAP, Three.js, CSS snippet'leri.
- **Dribbble** (dribbble.com): UI desenleri ve kompozisyon fikirleri; direkt kopyalamayın, ilham alın.
- **Lapa Ninja** (lapa.ninja): Landing page ve pazarlama sitesi tasarım galerisi.

---

## 🧭 Güncel Tasarım Ekosistemi (Beceriler + MCP)

Önerilen tasarım becerileri arasından göreve göre seçim:

| Görev | Birincil beceri | Not |
|---|---|---|
| Anti-slop landing / kurumsal site, tam sayfa akışı | `design-taste-frontend` (Taste 2.5.1) | Sıfırdan sayfa, redesign, "AI gibi duruyor" |
| Ürün UI, dashboard, ayarlar, veri arayüzü | `interface-design` + `oil-ui` | Uygulama içi ekranlar |
| Görsel yön keşfi / 3 yön karşılaştırma | `oil-ui` | Yön belirsizse |
| UI/UX denetimi (erişilebilirlik, layout, yazı, renk) | `better-interface` + `better-*` | Mevcut ekranı iyileştirme |
| Animasyon kararı, gesture, geçiş | `animate`, `gestures`, `choreograph` | Hareket tasarımı |
| Animasyon denetimi / performans | `review-animations`, `animation-performance` | Jank, gereksiz animasyon |
| Marka token'ları, canlı siteden çıkarma | `dembrandt`, `extract-design` (+ MCP) | Renk/tipografi/spacing token üretimi |
| Tasarım sistemi tutarlılığı | `dembrandt` paketi (45 beceri) | Bileşen ailesi, durum renkleri, ölçek |
| Mimari / akış diyagramı | `archify`, `diagram-design` | Sistem, sequence, ERD, lifecycle |
| İkon | `better-icons`, `svgrepo`, `omakase-icons`, `iconify` | Gerçek ikon adını doğrula, uydurma |
| Font keşfi ve tipografi kararı | `font-lab`, `google-design` | Font çifti, ölçek, Material ikon/font |
| Lottie animasyon varlığı | `lottiefiles` | Hazır animasyon arama/indirme |
| Derin UI denetimi ve polish | `impeccable` | Çok adımlı critique/audit/polish |

**MCP notu:** `dembrandt` MCP bağlıysa `extract-design` ile canlı siteden token okur (Playwright Chromium gerekir). Mevcutsa `better-icons`, `svgrepo`, `omakase-icons`, `google-design`, `font-lab`, `lottiefiles` ve `unslop` MCP'lerinden de yararlanın.

**Kural:** Önce projenin mevcut token'larını oku (`DESIGN.md`, CSS değişkenleri, Tailwind config). Yeni palet uydurma. Token yoksa `dembrandt`/`extract-design` ile çıkar, sonra `design-taste-frontend` veya `interface-design` ile uygula.

---

## 🛠️ Custom Subcommands

Bu beceri aşağıdaki alt-komutları destekler. Her komut çağrıldığında ilgili uzmanlık alanında çalıştırın:

| Komut | Açıklama |
|-------|----------|
| `craft` | Sıfırdan yeni bir UI bileşeni veya sayfa inşa et |
| `shape` | Layout, grid, kompozisyon yapısını belirle |
| `critique` | Mevcut UI/UX'i değerlendir, iyileştirme önerileri sun |
| `audit` | Tasarım sistemi tutarlılığı ve AI-slop kontrolü yap |
| `polish` | Mikro-detayları düzelt: spacing, alignment, renk, fine-tuning |
| `animate` | Kyle Zantos prensiplerine uygun animasyon ekle |
| `live` | Canlı prototip / demo oluştur |

---

## 📦 Motion Projesi Kurulumu

```bash
# Hızlı başlangıç
npm install motion

# Three.js + R3F kurulumu (isteğe bağlı)
npm install three @react-three/fiber @react-three/drei

# tsParticles (isteğe bağlı)
npm install @tsparticles/react @tsparticles/slim

# Locomotive Scroll v5 (isteğe bağlı)
npm install locomotive-scroll

# Anime.js v4 (isteğe bağlı)
npm install animejs
```
