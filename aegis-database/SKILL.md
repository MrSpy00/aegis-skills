---
name: aegis-database
description: "Aegis Database Engineering & Design Guide. Focuses on relational schema modeling (PostgreSQL, MySQL), indexing configurations, SQL migrations, connection pooling tuning, and NoSQL patterns."
version: 2.0.0
author: aegisCode
triggers:
  - "database"
  - "schema"
  - "migration"
  - "sql"
  - "nosql"
  - "postgresql"
  - "mysql"
  - "indexing"
---

# 🗄️ Aegis Database Engineering & Design Kılavuzu (v2.0)

Bu beceri; yüksek performanslı, veri bütünlüğünü en üst düzeyde koruyan, ölçeklenebilir veritabanı şemaları, gelişmiş indeksleme stratejileri ve kesintisiz göç (migration) süreçleri tasarlamak amacıyla oluşturulmuştur.

---

## 📈 Gelişmiş İndeksleme Stratejisi (Indexing)

İndeksler, doğru sorgu planları oluşturmak için kritik öneme sahiptir. Yanlış indeksleme performansı düşürür ve yazma yükünü artırır.

- **B-Tree**: Eşitlik (`=`), büyüklük/küçüklük (`<`, `>`, `<=`, `>=`) ve aralık (`BETWEEN`) sorguları için standart indeks türüdür.
- **Partial (Kısmi) Indexes**: Yalnızca belirli kriterleri karşılayan satırlar için indeks oluşturarak disk alanı tasarrufu sağlar (örneğin sadece aktif siparişler için: `CREATE INDEX idx_active_orders ON orders(user_id) WHERE status = 'PENDING'`).
- **GIN (Generalized Inverted Index)**: PostgreSQL'de JSONB dizileri veya tam metin aramaları (Full-Text Search) için kullanılır.

### 📄 EXPLAIN ANALYZE Kullanımı ve Sorgu Optimizasyonu
Veritabanında yavaş çalışan bir sorguyu optimize etmek için önce sorgunun önüne `EXPLAIN (ANALYZE, BUFFERS)` ifadesini ekleyerek sorgu planını inceleyin:

```sql
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM orders WHERE user_id = 4567 AND status = 'PENDING';
```

- **Sequential Scan (Seq Scan)** görüyorsanız: Tablo baştan sona taranıyor demektir. `user_id` kolonuna indeks eklenmelidir.
- **Index Scan** veya **Bitmap Index Scan** görüyorsanız: Sorgu indeks üzerinden verimli çalışıyor demektir.

---

## 🔄 Kesintisiz Şema Göçleri (Zero-Downtime Migrations)

Üretim ortamındaki büyük tablolar üzerinde yapılan göç işlemlerinde veritabanının kilitlenmesini (table lock) engellemek için şu adımları izleyin:

1. **Kolon Ekleme**: Kolonu `DEFAULT` değeri ve `NOT NULL` kısıtlaması olmadan ekleyin. Varsayılan değerler tabloyu kilitleyebilir.
2. **Concurrent Indexing**: İndeks oluştururken tablo kilitlerini önlemek için `CONCURRENTLY` ifadesini kullanın:
   ```sql
   CREATE INDEX CONCURRENTLY idx_users_email ON users(email);
   ```
3. **Kolon Silme / Değiştirme**: Kolonu doğrudan silmek yerine önce uygulamadan referansını kaldırın, ardından kolon boşaltılıp kaldırılmalıdır.

---

## ⚡ Bağlantı Havuzlama (Connection Pooling)

Veritabanı kaynaklarını korumak amacıyla bağlantı havuzu (connection pool) yönetimi optimize edilmelidir.

- **PgBouncer**: PostgreSQL önünde session, transaction veya statement modunda bağlantıları yönetmek için konumlandırılmalıdır.
- **Uygulama Seviyesi Limitler**: Havuz büyüklüğünü (Pool Size), uygulamanın maksimum aktif iş parçacığı sayısı ve veritabanının kaldırabileceği maksimum bağlantı limitine göre formüle edin:
  ```
  Max Connections = ((Core Count * 2) + Effective Spindle Count)
  ```

---

## 🧠 AI-Native & Vektör Veritabanı Yapılandırması

Yapay zeka modellerinin ürettiği embedding verilerini saklamak ve benzerlik aramaları (similarity search) yapmak için pgvector veya özel vektör veritabanları kurgulanmalıdır.

### 📄 pgvector ile HNSW İndeks ve Benzerlik Araması Örneği
```sql
-- pgvector eklentisini aktif et
CREATE EXTENSION IF NOT EXISTS vector;

-- Vektör kolonu içeren tablo oluştur (1536 boyutlu OpenAI embeddings için)
CREATE TABLE documents (
  id SERIAL PRIMARY KEY,
  content TEXT,
  embedding vector(1536)
);

-- HNSW İndeksi oluştur (Cosine benzerliği aramaları için son derece hızlıdır)
CREATE INDEX documents_embedding_hnsw_idx ON documents 
USING hnsw (embedding vector_cosine_ops);

-- Benzerlik Sorgusu (Cosine distance `<=>` operatorü kullanılır)
SELECT id, content, 1 - (embedding <=> $1) AS similarity 
FROM documents 
ORDER BY embedding <=> $1 
LIMIT 5;
```
