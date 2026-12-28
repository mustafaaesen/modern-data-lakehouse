--snapshot
--tablonun belirli bir aralığını kayıt altına alıp takip etme işlemidir.
--büyük tabloalrda tamamını almak yerine değişen ilgili bloğu almak daha efektif ve optimizedir 

--snapshit geçmişi inceleme 

SELECT 

	--değişiklşiklerin gerçekleştiiği zaman 
	committed_at,

	--snapshotın benzersiz kimliği 
	snapshot_id,

	--bir önceki snapshotın kimilği 
	parent_id,

	--gerçekleşen veri işleminin türü 
	operation ,

	--summary bir map yapısıdır snapshot istatistikleri tutar 
	element_at(summary, 'added_records') AS added_records, --eklenen kayıt sayısı 

	element_at(summary, 'deleted_records') AS deleted_records, --silinen kayıt sayısı 

	element_at(summary, 'total_records') AS total_records --toplam kayıt sayısı 


--$snapshot iceberg ün sunduğu metadata tablosundan özellikleri alma 

FROM iceberg.chinook."invoice_lab$snapshots"

ORDER BY committed_at DESC 


-- geçmiş snapshot içerisindeki veriyi sorgulama 

SELECT 
	'Historical' AS date_version,
	COUNT(*) AS total_records,
	SUM(total) AS total_revenue 
FROM iceberg.chinook.invoice_lab 

FOR VERSION AS OF 1482381342016477098   --belirtilen snapshoot id sindeki tablo durumunu okur 

UNION ALL 

--güncel tablo durumunu sorgulama 

SELECT 
	'Current' AS data_version,
	COUNT(*) AS total_records,
	SUM(total) AS total_revenue

FROM iceberg.chinook.invoice_lab 




--3)ROLLBACK 

--yukarıdaki sorgu sonunda total records 401 çıktı rollback kurtarma praitği yapılabilir 

--tablonun aktif veri durumunu geçmişteki snapshottan geri döndürme işlemidir .alter


--Eksik kayıt tespiti 
SELECT invoice_id -- geçmiş spanshot içinde bulunan fatura id leri 
FROM iceberg.chinook.invoice_lab
FOR VERSION AS OF 1482381342016477098

EXCEPT
	
SELECT invoice_id --güncel tablodaki fatura id leri 
FROM iceberg.chinook.invoice_lab

ORDER BY invoice_id

-- ALTER TABLE: Mevcut tablo üzerinde değişiklik yapar.

ALTER TABLE iceberg.chinook.invoice_lab

-- EXECUTE: Iceberg'in tablo prosedürünü çalıştırır.
-- rollback_to_snapshot: Belirtilen snapshot'ı
-- yeniden aktif tablo durumu haline getirir.

EXECUTE rollback_to_snapshot(1482381342016477098)
--aradaki işlemleri güncellenmeidği için bir önceki başarılı sonuca yani 412 kayıt ve güncellenen kaydoının ekski versiyonu gelecek

--ROLLBAKC KONTROLÜ 

SELECT 

	COUNT(*) AS total_records, --toplam fatura sayısı 
	SUM(total) AS total_revenue, --toplam ciro 

	COUNT_IF(invoice_id BETWEEN 401 AND 412)
		AS recovered_records,   --count_if ile yalnızca koşulu sağlayan satırları yani 12 faturayı listeleyerek kontrol etme 

	COUNT_IF(invoice_id=413)
		AS removed_records,  --merge ile eklenen 413 numaralı fatura gelemsi beklenemez 

	MAX(invoice_id) AS max_invoice_id --güncel en büyük fatura id si 

FROM iceberg.chinook.invoice_lab 



--5) SCHEMA EVOLUTION 

--mevcut tablo yapısının zaman içinde değişebilmesidir.alter
--örnein ödeme yöntemi kolonu mevcut kayıları tekrar yüklemeden eklenmek isteniyor oslun 

-- ADD COLUMN -> koloın ekleme 
-- DROP COLUMN -> kolon silme 
-- RENAME COLUMN -> kolon adı değiştirme 
-- ALTER COLUMN -> desteklenen veri tipi değişiklikleri 


ALTER TABLE iceberg.chinook.invoice_lab -- alter tablo yapısını güncelleme 

ADD COLUMN IF NOT EXISTS payment_method VARCHAR

--kontrol etme 

SELECT
    invoice_id,
    customer_id,
    total,
    payment_method

FROM iceberg.chinook.invoice_lab

ORDER BY invoice_id
LIMIT 10
