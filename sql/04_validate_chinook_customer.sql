--mutakabakat sorguları initial load için
-- Kaynak PostgreSQL tablosunun kontrolü
SELECT
    'PostgreSQL' AS data_source,
    COUNT(*) AS total_records,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(*) - COUNT(customer_id) AS null_ids
FROM chinook.public.customer

UNION ALL

-- Hedef Iceberg tablosunun kontrolü
SELECT
    'Iceberg' AS data_source,
    COUNT(*) AS total_records,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(*) - COUNT(customer_id) AS null_ids
FROM iceberg.chinook.customer;


-- Kaynak sistemdeki müşteri kayıtları
SELECT
    customer_id,
    first_name,
    last_name,
    company,
    city,
    state,
    country,
    support_rep_id
FROM chinook.public.customer

-- Kaynakta olup hedefte bulunmayan satırları getirir
EXCEPT

-- Hedef sistemdeki müşteri kayıtları
SELECT
    customer_id,
    first_name,
    last_name,
    company,
    city,
    state,
    country,
    support_rep_id
FROM iceberg.chinook.customer;


-- Hedef Iceberg tablosundaki kayıtlar
SELECT
    customer_id,
    first_name,
    last_name,
    company,
    city,
    state,
    country,
    support_rep_id
FROM iceberg.chinook.customer

-- Hedefte olup kaynakta bulunmayan kayıtlar
EXCEPT

-- Kaynak PostgreSQL tablosundaki kayıtlar
SELECT
    customer_id,
    first_name,
    last_name,
    company,
    city,
    state,
    country,
    support_rep_id
FROM chinook.public.customer;


--yetğim kayıt kontrolü
--müşterisi bulunmayan kayıtları getirir
SELECT
    i.invoice_id,
    i.customer_id,
    i.invoice_date,
    i.total

FROM iceberg.chinook.invoice i --sol tablo faturalar

LEFT JOIN iceberg.chinook.customer c --sağ tablo müşteriler
    ON i.customer_id = c.customer_id

--müşteri tablosunda eşleşmeyen kayıtları filtreleme

WHERE c.customer_id IS NULL;