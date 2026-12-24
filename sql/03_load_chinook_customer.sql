--postgresql üzerinden kaynak veirlerini iceberg tablosuna initial load aktarım 

CREATE TABLE iceberg.chinook.customer

--minio içerisinde parquet formatta saklama 

WITH(
    format = 'PARQUET'
)

--kaynak tabloadan gerekli kolonların seçilmesi 

AS
SELECT
    customer_id,     -- Müşteri kimliği
    first_name,      -- Ad
    last_name,       -- Soyad
    company,         -- Şirket
    city,            -- Şehir
    state,           -- Eyalet
    country,         -- Ülke
    support_rep_id   -- Müşteri temsilcisi
FROM chinook.public.customer;