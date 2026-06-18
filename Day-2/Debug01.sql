-- =============================================================================
-- Debug01 — JOIN Explosion (Inflated Revenue)
-- Database: latihan_sql | Customer: Andi Pratama (id = 1) | Periode: Mei 2026
-- =============================================================================
--
-- LAPORAN BUG:
--   Andi muncul dengan total ~4.9jt dan 8 order,
--   padahal cek manual cuma 2 order total 1.25jt
--   (Order 22 = 650rb, Order 26 = 600rb).
--
-- =============================================================================
-- 1. DIAGNOSIS (1–2 kalimat)
-- =============================================================================
--
-- Penyebab: Query melakukan LEFT JOIN ke `payments` DAN `shipments` sekaligus
-- padahal agregasi hanya butuh data dari `orders`. Order #22 punya 2 payment
-- × 1 shipment = 2 baris; Order #26 punya 3 payment × 2 shipment = 6 baris.
-- Cartesian product ini membuat COUNT/SUM menghitung baris hasil JOIN (8 baris),
-- bukan order unik (2 baris) — revenue jadi 650k×2 + 600k×6 = 4.900.000.
--
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 2. QUERY BUGGY (symptom — jangan dipakai untuk laporan revenue)
-- -----------------------------------------------------------------------------

select
  c.id,
  c.name,
  count(o.id)                as total_orders,
  sum(o.total)               as total_revenue
from customers c
left join orders   o   on o.customer_id = c.id
left join payments p   on p.order_id    = o.id
left join shipments s  on s.order_id    = o.id
where o.created_at >= '2026-05-01'
  and o.created_at <= '2026-05-31'
  and o.status in ('paid', 'shipped', 'delivered')
group by c.id, c.name
order by total_revenue desc;

-- Hasil Andi: total_orders = 8, total_revenue = 4.900.000  ← SALAH


-- -----------------------------------------------------------------------------
-- 3. DIAGNOSTIC — baseline: order Andi di Mei 2026 (tanpa JOIN payment/shipment)
-- -----------------------------------------------------------------------------

select
  o.id,
  o.customer_id,
  o.status,
  o.total,
  o.created_at
from orders o
where o.customer_id = 1
  and o.created_at >= '2026-05-01'
  and o.created_at <= '2026-05-31'
  and o.status in ('paid', 'shipped', 'delivered')
order by o.id;

-- Hasil benar: 2 baris → Order #22 (650.000) + Order #26 (600.000) = 1.250.000


-- -----------------------------------------------------------------------------
-- 4. DIAGNOSTIC — bukti JOIN explosion per order
-- -----------------------------------------------------------------------------

select
  o.id                         as order_id,
  o.total,
  count(distinct p.id)         as payment_count,
  count(distinct s.id)         as shipment_count,
  count(*)                     as joined_row_count
from orders o
left join payments  p on p.order_id = o.id
left join shipments s on s.order_id = o.id
where o.customer_id = 1
  and o.created_at >= '2026-05-01'
  and o.created_at <= '2026-05-31'
  and o.status in ('paid', 'shipped', 'delivered')
group by o.id, o.total
order by o.id;

-- Order #22: 2 payment × 1 shipment → 2 baris JOIN (bukan 1)
-- Order #26: 3 payment × 2 shipment → 6 baris JOIN (bukan 1)
-- Total baris JOIN Andi: 2 + 6 = 8  ← ini yang di-COUNT/SUM query buggy


-- -----------------------------------------------------------------------------
-- 5. DIAGNOSTIC — lihat baris duplikat mentah (tanpa GROUP BY)
-- -----------------------------------------------------------------------------

select
  c.id           as customer_id,
  c.name,
  o.id           as order_id,
  o.total        as order_total,
  p.id           as payment_id,
  p.status       as payment_status,
  s.id           as shipment_id,
  s.status       as shipment_status
from customers c
join orders o on o.customer_id = c.id
left join payments  p on p.order_id = o.id
left join shipments s on s.order_id = o.id
where c.id = 1
  and o.created_at >= '2026-05-01'
  and o.created_at <= '2026-05-31'
  and o.status in ('paid', 'shipped', 'delivered')
order by o.id, p.id, s.id;

-- 8 baris muncul untuk 2 order → setiap baris duplikat ikut di-sum


-- -----------------------------------------------------------------------------
-- 6. TEST VERIFIKASI — angka benar tanpa JOIN payment/shipment
--    (membuktikan akar masalah ada di JOIN, bukan di data order)
-- -----------------------------------------------------------------------------

select
  c.id,
  c.name,
  count(o.id)      as total_orders,
  sum(o.total)     as total_revenue
from customers c
left join orders o
  on o.customer_id = c.id
  and o.created_at >= '2026-05-01'
  and o.created_at <= '2026-05-31'
  and o.status in ('paid', 'shipped', 'delivered')
where c.id = 1
group by c.id, c.name;

-- Hasil Andi: total_orders = 2, total_revenue = 1.250.000  ← BENAR
--
-- Catatan: ini bukan "fix final" query laporan penuh — hanya bukti bahwa
-- agregasi revenue/order cukup dari tabel `orders` saja; JOIN ke payment/
-- shipment tidak diperlukan dan justru merusak hasil.
