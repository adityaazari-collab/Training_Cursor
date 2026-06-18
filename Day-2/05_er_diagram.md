# ER Diagram — Database `latihan_sql`

> E-Commerce Mini (Extended) — Hari 2  
> Sumber schema: `AI_Cursor/Hari-2-.../sql-playground/00_schema.sql`

## Diagram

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

## Ringkasan relasi

| Relasi | Kardinalitas | Keterangan |
|--------|--------------|------------|
| categories → categories | 1 : banyak | Sub-kategori (`parent_id`) |
| categories → products | 1 : banyak | Satu kategori punya banyak produk |
| customers → orders | 1 : banyak | `customer_id` nullable (guest checkout) |
| customers → reviews | 1 : banyak | Unique `(customer_id, product_id)` |
| products → order_items | 1 : banyak | Produk di banyak order |
| products → reviews | 1 : banyak | Banyak review per produk |
| products → inventory_log | 1 : banyak | Riwayat stok per produk |
| orders → order_items | 1 : banyak | Cascade delete |
| orders → payments | 1 : banyak | Bisa multi-payment |
| orders → shipments | 1 : banyak | Bisa multi-shipment |
| orders → inventory_log | 1 : banyak | `ref_order_id` opsional |

## Cara preview

- Buka file ini di Cursor / VS Code dengan preview Markdown
- Atau paste blok `erDiagram` ke [Mermaid Live Editor](https://mermaid.live)
