-- schema birbiriyle ilişkili tabloların gruplandırıldığı alandır

--test tabloalrı iceberg catalogunun demo schema sında tutulacak

CREATE SCHEMA IF NOT EXISTS iceberg.demo 
WITH (location='s3://lakehouse/warehouse/demo');

--Üç sütunlu iceberg tablosu oluşturur

CREATE TABLE IF NOT EXISTS iceberg.demo.sales_test(

    sale_id BIGINT, --satıl numarası tam sayı
    product VARCHAR, --ürün adı metin
    amount DECIMAL(10,2) --Tutar 10 basamak 2 si ondalıklı

)

WITH(
    format= 'PARQUET'  --analiz için sütun bazlı dosya biçimi
);


--Tabloya üç önrek ekleme

INSERT INTO iceberg.demo.sales_test(sale_id,product,amount)
VALUES
      (1, 'Album A', 120.00),
      (2, 'Album B', 60.75),
      (3, 'Album C', 89.99);



--kayıtları satış sırasına göre sıralyıp okuma

SELECT *
FROM iceberg.demo.sales_test
ORDER BY sale_id;



-- kayıt sayısını ve toplam tutarı hesaplama

SELECT
    COUNT(*) AS sale_count,
    SUM(amount) AS total_amount
FROM iceberg.demo.sales_test;


