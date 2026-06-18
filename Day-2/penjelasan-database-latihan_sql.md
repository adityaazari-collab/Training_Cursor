# Penjelasan Database `latihan_sql`

> Dokumen ini menjelaskan database latihan Hari 2 — **E-Commerce Mini**.  
> Database sudah terkoneksi di MySQL lokal (`127.0.0.1:3306`) dan siap dipakai.

---

## 1. Ini database untuk bisnis apa?

Database ini mensimulasikan **toko online (e-commerce)** — seperti Shopee atau Tokopedia versi kecil.

Alurnya sederhana:

1. **Pelanggan** mendaftar dan membeli barang
2. **Produk** dijual per kategori (elektronik, fashion, grocery, dll.)
3. **Order (pesanan)** dibuat — berisi daftar barang yang dibeli
4. **Pembayaran** dicatat (GoPay, transfer, kartu kredit, COD, dll.)
5. **Pengiriman** dilacak lewat kurir (JNE, JNT, GoSend, dll.)
6. **Review** dari pelanggan untuk produk yang sudah dibeli
7. **Stok** barang dicatat di log inventori

Database ini **bukan produksi nyata**, melainkan bahan latihan untuk belajar SQL — memahami struktur data, menulis query, debug, dan refactor.

**Contoh nyata dari data:**
- Andi Pratama (Jakarta, tier gold) pernah order mouse, headphone, speaker
- Ada order **guest checkout** (tanpa akun) — customer_id kosong
- Ada customer **Mira** yang sudah daftar tapi belum pernah order
- Produk seperti Mouse Wireless, Coffee Maker, Sneakers, dll.

---

## 2. Ada tabel apa saja?

Database ini punya **9 tabel**. Hubungannya bisa dibayangkan seperti ini:

```
categories ──► products ◄── order_items ──► orders ──► customers
                  │              │            │
                  │              │            ├── payments
                  │              │            └── shipments
                  ├── reviews ◄──┘
                  └── inventory_log
```

### Ringkasan setiap tabel

| Tabel | Fungsi (bahasa mudah) | Jumlah data |
|-------|------------------------|-------------|
| **categories** | Kategori produk (Electronics, Fashion, Grocery, dll.) — bisa punya sub-kategori | 7 baris |
| **customers** | Data pembeli: nama, email, kota, tier membership | 13 baris |
| **products** | Barang yang dijual: SKU, nama, harga, stok, kategori | 15 baris |
| **orders** | Header pesanan: siapa beli, status, total bayar, tanggal | 28 baris |
| **order_items** | Detail isi pesanan: produk apa, berapa qty, harga saat order | 46 baris |
| **reviews** | Ulasan pelanggan: rating 1–5 + komentar | 16 baris |
| **payments** | Catatan pembayaran per order (metode, jumlah, status) | 30 baris |
| **shipments** | Catatan pengiriman (kurir, nomor resi, status kirim) | 25 baris |
| **inventory_log** | Riwayat pergerakan stok (masuk, keluar, adjustment) | 11 baris |

### Detail kolom penting per tabel

**customers**
- `name`, `email`, `city` — identitas pelanggan
- `tier` — level membership: `regular` | `silver` | `gold` | `platinum`

**products**
- `sku` — kode unik produk (contoh: SKU-001)
- `price`, `stock` — harga dan stok tersedia
- `is_active` — `1` = masih dijual, `0` = discontinued
- `category_id` — terhubung ke tabel `categories`

**orders**
- `customer_id` — bisa **NULL** (guest checkout, beli tanpa akun)
- `status` — `pending` | `paid` | `shipped` | `delivered` | `cancelled` | `refunded`
- `subtotal`, `discount`, `total` — ringkasan nominal

**order_items**
- `qty`, `unit_price` — jumlah dan harga saat order (snapshot)
- `line_total` — otomatis dihitung: qty × unit_price

**payments**
- `method` — `cc` | `gopay` | `ovo` | `transfer` | `cod` | dll.
- `status` — `pending` | `success` | `failed` | `refunded`

**shipments**
- `courier` — `jne` | `jnt` | `sicepat` | `gosend` | `grabexpress`
- `status` — `pending` | `picked_up` | `in_transit` | `delivered` | `returned`

---

## 3. Hubungan antar tabel

### 3.1 Tabel mana yang terhubung ke tabel mana?

| Tabel induk | Tabel anak | Kolom penghubung |
|-------------|------------|------------------|
| `categories` | `categories` | `parent_id` → `id` (sub-kategori) |
| `categories` | `products` | `products.category_id` → `categories.id` |
| `customers` | `orders` | `orders.customer_id` → `customers.id` |
| `customers` | `reviews` | `reviews.customer_id` → `customers.id` |
| `products` | `order_items` | `order_items.product_id` → `products.id` |
| `products` | `reviews` | `reviews.product_id` → `products.id` |
| `products` | `inventory_log` | `inventory_log.product_id` → `products.id` |
| `orders` | `order_items` | `order_items.order_id` → `orders.id` |
| `orders` | `payments` | `payments.order_id` → `orders.id` |
| `orders` | `shipments` | `shipments.order_id` → `orders.id` |
| `orders` | `inventory_log` | `inventory_log.ref_order_id` → `orders.id` |

**Peta relasi singkat:**

```
categories ──► products ◄── order_items ──► orders ──► customers
     │              │              │            │
     └── (sub-kat)  │              │            ├── payments
                    ├── reviews ◄──┘            └── shipments
                    └── inventory_log ◄─────────────┘
```

### 3.2 Apa artinya hubungan tersebut dalam konteks bisnis?

| Relasi | Arti dalam bisnis | Contoh dari data |
|--------|-------------------|------------------|
| **categories → products** (1 : banyak) | Satu kategori bisa berisi banyak produk | Kategori *Peripherals* berisi Mouse, Keyboard, USB Cable |
| **categories → categories** (1 : banyak) | Satu kategori bisa punya sub-kategori | *Electronics* punya anak *Audio* dan *Peripherals* |
| **customers → orders** (1 : banyak) | Satu customer bisa punya banyak order | Andi Pratama punya order #1, #6, #12, #22, #26 |
| **customers → reviews** (1 : banyak) | Satu customer bisa kasih banyak review ke produk berbeda | Andi review mouse, notebook, headphone, speaker |
| **orders → order_items** (1 : banyak) | Satu order bisa berisi banyak barang | Order #1 berisi mouse + 5 notebook + pen |
| **products → order_items** (1 : banyak) | Satu produk bisa muncul di banyak order | Mouse Wireless (SKU-001) dibeli di order #1, #7, #16, #26 |
| **orders → payments** (1 : banyak) | Satu order bisa punya lebih dari satu catatan pembayaran | Order #26 punya 3 payment (2 gagal, 1 sukses) |
| **orders → shipments** (1 : banyak) | Satu order bisa punya lebih dari satu pengiriman | Order #26 dikirim ulang setelah return |
| **products → reviews** (1 : banyak) | Satu produk bisa direview oleh banyak customer | Coffee Maker direview Gita dan Kartika |
| **customers + products → reviews** (1 : 1 per pasangan) | Satu customer hanya boleh 1 review per produk | Andi sudah review mouse — tidak bisa review mouse lagi |
| **products → inventory_log** (1 : banyak) | Satu produk punya banyak riwayat pergerakan stok | Notebook punya log stok masuk, keluar, dan adjustment |
| **orders → inventory_log** (1 : banyak, opsional) | Pergerakan stok bisa dikaitkan ke order tertentu | Stok mouse berkurang saat order #1 dibuat |

**Contoh kalimat bisnis yang mudah diingat:**

- *"Satu **customer** bisa punya **banyak order**"* — Andi belanja berkali-kali
- *"Satu **order** berisi **banyak produk**"* — lewat tabel `order_items`
- *"Satu **produk** masuk ke **banyak order**"* — mouse laku di banyak transaksi
- *"Satu **order** bisa punya **banyak payment** atau **banyak shipment**"* — retry bayar atau kirim ulang
- *"Order bisa **tanpa customer**"* — guest checkout (order #27, `customer_id` NULL)

**Urutan alur bisnis saat transaksi:**

```
Customer ──► Order ──► Order Items ──► Product
                │            │
                ├── Payment  └── (harga & qty tercatat saat order)
                ├── Shipment
                └── Inventory Log (stok berkurang)
```

---

## 4. Info apa saja yang paling penting?

### A. Alur bisnis utama (yang paling sering di-query)

```
Customer → Order → Order Items → Product
                ↘ Payment
                ↘ Shipment
```

Kalau mau jawab pertanyaan bisnis, biasanya mulai dari sini:
- *"Siapa yang beli?"* → `customers` + `orders`
- *"Beli apa?"* → `order_items` + `products`
- *"Sudah bayar belum?"* → `payments`
- *"Sudah sampai belum?"* → `shipments`

### B. Relasi antar tabel (foreign key)

> Penjelasan lengkap ada di **Bagian 3** di atas.

### C. Data penting untuk latihan debug (Hari 2)

Database ini sengaja punya beberapa **kasus khusus** untuk latihan:

| Kasus | Contoh | Kenapa penting |
|-------|--------|----------------|
| Guest checkout | Order #27, `customer_id = NULL` | Query `NOT IN` bisa salah kalau ada NULL |
| Customer tanpa order | Mira (id 13) | Latihan cari customer yang belum pernah beli |
| Multi payment/shipment | Order #22, #26 | JOIN bisa "meledak" — revenue jadi dobel |
| Order jam malam | Order #28, 31 Jan 18:45 | Filter `BETWEEN` tanggal bisa miss data |
| Produk discontinued | SKU-015, `is_active = 0` | Rata-rata review harus filter produk aktif |
| Stok habis | SKU-014, stock = 0 | Latihan filter ketersediaan produk |
| Subtotal tidak match | Order #14 | Latihan validasi data antar tabel |

### D. Angka kunci (snapshot saat ini)

| Metrik | Nilai |
|--------|-------|
| Total customer | 13 |
| Total produk | 15 |
| Total order | 28 |
| Total item terjual (baris) | 46 |
| Periode order | Sep 2025 – Jun 2026 |
| Kota customer | Jakarta, Bandung, Surabaya, Yogyakarta |

### E. Koneksi database

| Setting | Nilai |
|---------|-------|
| Host | `127.0.0.1` |
| Port | `3306` |
| Database | `latihan_sql` |
| User | `root` |
| Password | *(kosong)* |

---

## 5. Ringkasan data sample

> Jawaban untuk eksplorasi data dari `01_sample_data.sql` (Sesi 5 — Pertanyaan 3).

### 5.1 Ada berapa customer, produk, dan order?

| Entitas | Jumlah | Keterangan singkat |
|---------|--------|--------------------|
| **Customer** | **13** | 12 customer aktif belanja + 1 (Mira) belum pernah order |
| **Produk** | **15** | Lintas 7 kategori (Electronics, Stationery, Grocery, Fashion, Home, Audio, Peripherals) |
| **Order** | **28** | Periode Sep 2025 – Jun 2026, termasuk 1 guest checkout |

**Customer yang terdaftar (13 orang):**

| ID | Nama | Kota | Tier |
|----|------|------|------|
| 1 | Andi Pratama | Jakarta | gold |
| 2 | Budi Santoso | Bandung | silver |
| 3 | Citra Dewi | Jakarta | regular |
| 4 | Dewi Lestari | Surabaya | platinum |
| 5 | Eka Wijaya | Jakarta | regular |
| 6 | Fajar Nugroho | Yogyakarta | silver |
| 7 | Gita Permata | Bandung | gold |
| 8 | Hadi Kusuma | Surabaya | regular |
| 9 | Indra Mahesa | Jakarta | silver |
| 10 | Joko Anwar | Yogyakarta | regular |
| 11 | Kartika Sari | Bandung | platinum |
| 12 | Lina Marlina | Jakarta | regular |
| 13 | Mira Anggraini | Jakarta | regular *(belum pernah order)* |

### 5.2 Produk apa saja yang tersedia?

**15 produk** di database:

| SKU | Nama produk | Harga | Stok | Status |
|-----|-------------|-------|------|--------|
| SKU-001 | Mouse Wireless Logi | 150.000 | 50 | Aktif |
| SKU-002 | Keyboard Mech RGB | 850.000 | 20 | Aktif |
| SKU-003 | Notebook A5 100 Page | 35.000 | 200 | Aktif |
| SKU-004 | Coffee Beans Arabica | 180.000 | 30 | Aktif |
| SKU-005 | USB-C Cable 1m | 45.000 | 100 | Aktif |
| SKU-006 | Headphone Bluetooth | 1.250.000 | 15 | Aktif |
| SKU-007 | Speaker Portable | 650.000 | 25 | Aktif |
| SKU-008 | T-Shirt Cotton XL | 125.000 | 80 | Aktif |
| SKU-009 | Sneakers Running 42 | 850.000 | 18 | Aktif |
| SKU-010 | Pen Gel Hitam 0.5 | 12.000 | 500 | Aktif |
| SKU-011 | Coffee Maker 1L | 1.450.000 | 8 | Aktif |
| SKU-012 | Bedsheet Queen Size | 320.000 | 40 | Aktif |
| SKU-013 | Green Tea 100g | 45.000 | 60 | Aktif |
| SKU-014 | Webcam Full HD | 480.000 | **0** | Aktif *(stok habis)* |
| SKU-015 | Old Modem ADSL | 200.000 | 5 | **Discontinued** |

**Catatan:**
- **14 produk aktif** (`is_active = 1`) — masih dijual di toko
- **SKU-014** — masih aktif tapi stok 0 (tidak bisa dibeli)
- **SKU-015** — sudah discontinued (`is_active = 0`)

### 5.3 Apa status order yang ada?

Database punya **6 status order**:

| Status | Jumlah | Arti (bahasa mudah) | Contoh order |
|--------|--------|---------------------|--------------|
| **delivered** | 18 | Pesanan sudah sampai ke customer | #1, #3, #4, #27 (guest) |
| **paid** | 5 | Sudah dibayar, belum tentu sudah dikirim | #2, #8, #22, #26 |
| **shipped** | 2 | Sedang dalam pengiriman | #18, #23 |
| **pending** | 1 | Baru dibuat, belum dibayar | #25 |
| **cancelled** | 1 | Dibatalkan | #5 |
| **refunded** | 1 | Uang dikembalikan | #9 |

**Alur status order (umumnya):**

```
pending → paid → shipped → delivered
   ↓         ↓
cancelled  refunded
```

**Query verifikasi cepat:**

```sql
SELECT status, COUNT(*) AS jumlah
FROM orders
GROUP BY status
ORDER BY jumlah DESC;
```

---

## 6. ER Diagram (Mermaid)

Diagram entity-relationship untuk semua **9 tabel** dan hubungannya. Format lengkap juga disimpan di [`05_er_diagram.md`](./05_er_diagram.md).

```mermaid
erDiagram
    categories ||--o{ categories : "parent_id"
    categories ||--o{ products : "category_id"
    customers ||--o{ orders : "customer_id"
    customers ||--o{ reviews : "customer_id"
    products ||--o{ order_items : "product_id"
    products ||--o{ reviews : "product_id"
    products ||--o{ inventory_log : "product_id"
    orders ||--o{ order_items : "order_id"
    orders ||--o{ payments : "order_id"
    orders ||--o{ shipments : "order_id"
    orders ||--o{ inventory_log : "ref_order_id"

    categories {
        int id PK
        varchar name UK
        int parent_id FK
        timestamp created_at
    }

    customers {
        int id PK
        varchar name
        varchar email UK
        varchar city
        varchar tier
        timestamp created_at
    }

    products {
        int id PK
        varchar sku UK
        varchar name
        int category_id FK
        decimal price
        int stock
        tinyint is_active
        timestamp created_at
    }

    orders {
        int id PK
        int customer_id FK "nullable"
        varchar status
        decimal subtotal
        decimal discount
        decimal total
        timestamp created_at
        timestamp updated_at
    }

    order_items {
        int id PK
        int order_id FK
        int product_id FK
        int qty
        decimal unit_price
        decimal line_total "generated"
    }

    reviews {
        int id PK
        int customer_id FK
        int product_id FK
        tinyint rating
        text comment
        timestamp created_at
    }

    payments {
        int id PK
        int order_id FK
        varchar method
        decimal amount
        varchar status
        timestamp paid_at
        timestamp created_at
    }

    shipments {
        int id PK
        int order_id FK
        varchar courier
        varchar tracking_no
        varchar status
        timestamp shipped_at
        timestamp delivered_at
        timestamp created_at
    }

    inventory_log {
        int id PK
        int product_id FK
        varchar movement_type
        int qty_change
        varchar reason
        int ref_order_id FK "nullable"
        timestamp created_at
    }
```

---

## Referensi file SQL

| File | Lokasi |
|------|--------|
| Schema (struktur tabel) | `AI_Cursor/Hari-2-.../sql-playground/00_schema.sql` |
| Sample data | `AI_Cursor/Hari-2-.../sql-playground/01_sample_data.sql` |
| ER Diagram | `VCS_CURSOR/Day-2/05_er_diagram.md` |

---

*Dibuat: 18 Juni 2026 — verifikasi koneksi & row count ke database `latihan_sql`.*
