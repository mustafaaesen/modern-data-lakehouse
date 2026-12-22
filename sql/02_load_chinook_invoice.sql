-- chinooktan aktarılan dosyları ayrı bir şemada toplar

CREATE SCHEMA IF NOT EXISTS iceberg.chinook 
WITH (location= 's3://lakehouse/warehouse/chinook');


--kaynak faturaları okuyuo yeni bir iceberg tablosuna yazma
--CREATE TABLE AS SELECT-> kaynak sonucundan yeni bir tablo oluşturur

CREATE TABLE iceberg.chinook.invoice
WITH   (
    format= 'PARQUET'
)

AS 
SELECT

        invoice_id, --fatura id
        customer_id, --müşteri id
        invoice_date, --fatura tarihi
        billing_country,  --faturanın kesildiği ülke
        total  --toplam tutar

FROM chinook.public.invoice;


--kaynak ve hedefin satır saılarını ve toplamlarını karşılaştırma

SELECT 
    'source_postgresql' AS date_source,
    COUNT(*) AS row_count,
    SUM(total) AS total_amount
FROM chinook.public.invoice

UNION ALL 

SELECT 
    'target_iceberg' AS data_source,
    COUNT(*) AS row_count,
    SUM(total) AS total_amount 
FROM iceberg.chinook.invoice;

