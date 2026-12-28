--loading strategies 

--1) FULL LOAD / FULL REFRESH

--CREATE OR REPLACE 
--tablo yoksa oluşturur varsa mevcudu yeni sorgu sonucuyla değiştirir

--iceberg bu dğeişimi atomik olarak yapar 
--ATOMIC --> bir değişimin ya tamamen gerçekleşmesi ya da gerçekleşmeden öncekieski halinin korunması şeklidir.
--klasik truncate edip insert edince işlem biri başarısız olursa hedef boş kalabilir 


CREATE OR REPLACE TABLE iceberg.chinook.invoice_lab


--veri dosyalarının saklanacağı format

WITH(
    format='PARQUET'
)

--kaynaktaki tüm faturları yeni hedefe aktarma

AS
SELECT

    invoice_id,
    customer_id,
    invoice_date,
    billing_country,
    total

FROM chinook.public.invoice;


--aktarımı doğrulama kayot sayısıs unique id ve total ciro ile 

SELECT 
    COUNT(*) AS total_records,
    COUNT(DISTINCT invoice_id) AS unique_invoices,
    SUM(total) AS total_revenue
FROM iceberg.chinook.invoice_lab;



--_________________________________________

--silme öncesi etkilenecek veri tespiti için fatura dönemlerini ay bazında inceleme

SELECT 

    --fatura tarihini ay baızna indirgeme 
    DATE_TRUNC('month', invoice_date) AS invoice_month,

    --ilgili aydaki fatura sayısı
    COUNT(*) AS invoice_count,

    --ilgili ayın toplam cirosu 
    SUM(total) AS monthly_revenue

FROM iceberg.chinook.invoice_lab

--ay bazında gruplama

GROUP BY DATE_TRUNC('month', invoice_date)

--en eski dönemden sıralama

ORDER BY invoice_month 

--ilk 5 ay 

LIMIT 5
--PRE VALIDATION bitiş 


-- DELETE FROM: belitilen tarihin silinemi 

DELETE FROM iceberg.chinook.invoice_lab

-- Şubat ayının başlangıcı dahil
WHERE invoice_date >= TIMESTAMP '2021-02-01 00:00:00'

-- Mart ayının başlangıcı hariç
AND invoice_date < TIMESTAMP '2021-03-01 00:00:00'


--INSERT silinen dönemin yeniden yüklenmesi 

INSERT INTO iceberg.chinook.invoice_lab (
    invoice_id,
    customer_id,
    invoice_date,
    billing_country,
    total
)

-- PostgreSQL kaynağından alma
SELECT
    invoice_id,
    customer_id,
    invoice_date,
    billing_country,
    total

FROM chinook.public.invoice

-- DELETE işleminde kullanılan tarihlerin eklenmesi

WHERE invoice_date >= TIMESTAMP '2021-02-01 00:00:00'
AND invoice_date < TIMESTAMP '2021-03-01 00:00:00'

--delet iinsert ün riski işlemlerden birinin başarısız olması kaynakta veri eksikliğine yol açabilir buna partial failure kısmı başarısızlık denir 

--iki sorgunun tek bşlarına atomik olmaları bu durumu engelleyemez bu yüzden prod mimarilerde staging tabloalr 
--atomik değiştirme veya merge  tercih edilebilir 



--3) INCREMENTAL LOAD 
--artımlı yükleme son başarılı aktarımdan sonra değişen veya yeni eklenen kayıtların aktarılmasıdır
-- büyük tablolarda sadece değişen kayıtların aktarılması üzerine kuruludur
--WATERMARK-> aktarımın nerede kaldığını belirlemek için kullnaılan referans değerdir 
--created_at updated_at gibi referrans kolonlar kullanılır bu praitkte invoice_id seçilmiştir

--yeni veri gelme senaryosu için son 12 kayıt silinerek hazılrık yapılır orijinal kaynak değil yedek kullanılacak

DELETE FROM iceberg.chinook.invoice_lab
WHERE invoice_id > 400 --400 den sonraki kayıtları silme

--watermark kontrolü 

SELECT 
	--hedefte mevcut kontrol 
	COUNT(*) AS total_records,
	--son aktarışmış fatura için id max değeri tespiti
	MAX(invoice_id) AS latest_watermark
FROM iceberg.chinook.invoice_lab


--kaynakta bulunan 412 kaydın hedefte eksik olan 12 sini aktarma 

INSERT INTO iceberg.chinook.invoice_lab(
	invoice_id,
	customer_id,
	invoice_date,
	billing_country,
	total 
)

--postgresql kaynağından kayıtları aktarma 
SELECT 
	invoice_id,
	customer_id,
	invoice_date,
	billing_country,
	total 
FROM chinook.public.invoice

--kaynakta fatura id si hedeftekinden büyük olan tüm kayıtları aktararak incremental load tamamlanır 
WHERE invoice_id > (
	--sclaer subquery->tek değer döndüren alt sorgu 
	-->MAX ile son aktarılan fatura id si bulunur COALESCE ile hedef tablo boşsa 0 kabul edilir 

	SELECT COALESCE(MAX(invoice_id), 0) 

	FROM iceberg.chinook.invoice_lab

)

--burada 400 statik yazılmadı incremental mantığı için son id ne kadar büyükse ondan büyük kayıt yeni aktarımdır mantığı kullanılarak 

--AVANTAJLAR dinamik çalışır gereksiz aktarımı azaltır uygulaması kolaydır
--DEZAVANTAJLAR eski kayıt güncellemelrini yaklayamaz silinen kayıtları algılayamaz geç gelen düşük id li kayıtları kaçırabilir 

--4)IDEMPOTANCY 

--Idempotany-> bir işlemin aynı girdilerle tekrar çalıştırıldığında aynı sonucu vermesi işlemidir
--aktarım vs yarıda kalınca tekra çalışsınca mükerre kayıt oluşmamasıdır

--yularıdaki ekleme sorgusu tekrar çalışınca bir şey eklenemsi beklenmez 

--veri bütünlüğü kontrolü 
SELECT
    -- Toplam kayıt sayısı
    COUNT(*) AS total_records,

    -- Benzersiz fatura sayısı
    COUNT(DISTINCT invoice_id) AS unique_invoices,

    -- Mükerrer kayıt sayısı (ID'lerin NULL olmadığı varsayımıyla)
    COUNT(*) - COUNT(DISTINCT invoice_id) AS duplicate_count,

    -- Güncel watermark
    MAX(invoice_id) AS last_watermark,

    -- Toplam ciro
    SUM(total) AS total_revenue

FROM iceberg.chinook.invoice_lab



--5) MERGE UPSERT 
--MERGE-> kaynak ve hedefi bir anahtar üzerinden karşılaştırarak koşula göre günzelleme ekleme veya silme yapar 
--UPSERT -> UPDATE  + INSERT 


-- kaynak sistemde 100 numaralı faturanın tutarının güncellendiği ve 413 id li yeni fatura oluştuğu üzerinden iki senaryo üzerinden test edilecek 


--MERGE INTO -> değişikliklerin uygulanacağı hedef tablo 
MERGE INTO iceberg.chinook.invoice_lab AS t 
--USING karşılaştırma yapılacak hedef veri kümesi 
--prod ortamda stage kümesi bullunur genellikle 

USING(

	--values ile tablo şeklinde örnek kayıt oluşturma 
	VALUES
		(100,1, TIMESTAMP '2021-02-10 00:00:00',
		'USA',  DECIMAL '999.99'),
		(413, 2, TIMESTAMP '2026-12-26 00:00:00',
         'Germany', DECIMAL '150.00')
--s source kaynak
--values içindeki kolonları isimlendirme 

)AS s(
	invoice_id,
	customer_id,
	invoice_date,
	billing_country,
	total
)

--kaynak ve hedefi fatura id üzerinden eşleştirme 
ON t.invoice_id = s.invoice_id

WHEN MATCHED AND t.total IS DISTINCT FROM s.total  --when matched kayıt hedefte mevcutsa is distinct from null değerleri de dikkate alarak 
THEN UPDATE SET     --tutarların farklı olup olmadığını kontrol eder 
	total=s.total   --güncelleme için çalışan kısım 



WHEN NOT MATCHED THEN--kaynak hedefte bulunmuyors ekler 
	INSERT(
        invoice_id,
        customer_id,
        invoice_date,
        billing_country,
        total
    )
    VALUES (
        s.invoice_id,
        s.customer_id,
        s.invoice_date,
        s.billing_country,
        s.total
)
	


	--merge mantığı id üzerinden eşleştir kayıt var mı varsa güncel mi güncelse işlem yapma değilse güncelle (update) 
												--kayot yoksa ekle INSERT 

--doğrulama sorguları 
-- MERGE işleminden etkilenen faturaları inceleme
SELECT
    invoice_id,
    customer_id,
    invoice_date,
    billing_country,
    total,

    -- Window Function ile filtrelenen kayıt sayısını gösterme
    COUNT(*) OVER () AS matched_records

FROM iceberg.chinook.invoice_lab

-- IN ile birden fazla fatura kimliğini filtreleme
WHERE invoice_id IN (100, 413)

ORDER BY invoice_id