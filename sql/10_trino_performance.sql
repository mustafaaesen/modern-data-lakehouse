--1) EXPLAIN 
--sorguyu çalıştırmadan trinonun oluşturduğu çalışma planını gösterir 

EXPLAIN

SELECT 

	billing_country, --ülke bazında analiz 
	SUM(total) AS total_revenue --her üşkenin toplam cirosunu hesaplama 

FROM iceberg.chinook.invoice 
WHERE invoice_date >= TIMESTAMP '2021-01-01 00:00:00' --2*21 ve sonrasındaki faturalar 

GROUP BY billing_country --ülke seviyesinde gruplama 
ORDER BY total_revenue DESC --en yüksek cirodan başlayarak sıralama 


--2) EXPLAIN ANALYZE 
--sorguyu çalıştırr ve metriklerini döner 


EXPLAIN ANALYZE

SELECT 

	billing_country, --ülke bazında analiz 
	SUM(total) AS total_revenue --her üşkenin toplam cirosunu hesaplama 

FROM iceberg.chinook.invoice 
WHERE invoice_date >= TIMESTAMP '2021-01-01 00:00:00' --2*21 ve sonrasındaki faturalar 

GROUP BY billing_country --ülke seviyesinde gruplama 
ORDER BY total_revenue DESC --en yüksek cirodan başlayarak sıralama 



--3) PREDICATE PUSHDOWN &COLUMN PROJECTION 
--gereksiz veri okumayı azaltmanın yollarını verir 

--referens sorgu 

EXPLAIN ANALYZE

SELECT *
FROM iceberg.chinook.invoice  --türm kayıtları ookuyarak karşılaştırma yapıalcak referens veriler elde etme  BASELINE 

--column projection sadece gerekli kolonların okunmasıdır 
--aynı tablo aynı kayıt saayısıyla daha az kolon kullanılarak okunması 

EXPLAIN ANALYZE 

SELECT 
	invoice_id,
	total --sorgu için gerekli kolonların kullanılması 
	
FROM iceberg.chinook.invoice --aynı tablodan 

--Layout: [invoice_id:integer, total:decimal(10,2)] ile doğrulandı 




--predicate pushdown  filtre koşulunun kaynağa iletilmesi 
--normalde sorgu veriyi okuyup sonra filtreleyebilir bu yöntemle desteklenen filtreler kaynağa iletilerek gereksiz veri okumaası azaltılabilir
--bu sayede optimize ve daha hızlı sorgular elde edilir

EXPLAIN ANALYZE --gerçek sonuçları metrikleri inceleme

SELECT 
	invoice_id,
	total  --önceki sorguyla aynı veriler 
FROM iceberg.chinook.invoice 

WHERE invoice_id <= 10 --sadece ilk 10 fatura istenmesi bu filtre trino connectora iletilebilir 


--4) PARTITION PRUNING 
--gereksiz veri bölümlerinin atlanması 
--partititon verinin belirli özelliklere göre bölümlere ayrılmasıdır 
-- 5 yıllık fatura yıllara göre bölünebilir belirli bir yıl sorgulandıığında diğerleri atlanabilir 

--partition'lı tablo olutşurma

CREATE TABLE iceberg.chinook.invoice_partitioned  --mevcut tablodan partititon'lı tablo oluşturma 

WITH (
	format= 'PARQUET',  -- sütun bazlı depolama fformatı 
	--iceberg birden fazla partition kuralı kabuıl eder liste kullanılabilir 

	--fatura bölümünden yılı kullanrak verileri yıllara göre formatlama 

	partitioning= ARRAY['year(invoice_date)']

)

AS
SELECT 
	invoice_id,
	customer_id,
	invoice_date,
	billing_country,
	total 

FROM iceberg.chinook.invoice 


--iceberg parititon inceleme 

SELECT 
	--partition değerini gösterir 
	partition,
	record_count, --her partition içindeki kayıt sayısı 
	file_count, --her partition içerisindeki veri dosyası 
	
	ROUND(total_size / 1024.0, 2) AS size_kb --dosya boyutunu byte'tan KB'ye çevirir 
FROM iceberg.chinook."invoice_partitioned$partitions"


--partition pruning testi 
EXPLAIN ANALYZE 

SELECT 
	invoice_id,
	customer_id,
	invoice_date,
	billing_country,
	total 
--yıllık partition oluşturulacak tablo 
FROM iceberg.chinook.invoice_partitioned 


WHERE invoice_date >= TIMESTAMP '2021-01-01 00:00:00'
AND invoice_date < TIMESTAMP '2022-01-01 00:00:00'



