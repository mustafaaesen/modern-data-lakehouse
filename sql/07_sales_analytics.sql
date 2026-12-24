--SQL analiz sorguları 

--Müşteri baıznda gelir analizi 
--harcaması 40 birimden fazla olan müşterilerin fatura sayısını ve harcama ortalamasının tespiti

SELECT 

	--müşteri kimliği
	c.customer_id,

	--ad soyad tek kolonda birleştirme 
	CONCAT(c.first_name,' ',c.last_name) AS customer_name,

	--müşteri ülkesi
	c.country,

	--fatura sayısı
	COUNT(i.invoice_id) AS invoice_count,

	--toplam harcama
	SUM(i.total) AS total_spent,

	--ortalama fatura tutarı
	ROUND(AVG(i.total),2) AS avg_invoice_amount

--müşteri tablosu
FROM iceberg.chinook.customer c

--faturası bulunan müşterileri eşleştirme 

INNER JOIN iceberg.chinook.invoice i
	ON c.customer_id = i.customer_id

--müşteri bazında gruplama
GROUP BY
	c.customer_id,
	c.first_name,
	c.last_name,
	c.country

--toplam harcamsı 40 üzerindeki müşteriler
HAVING SUM(i.total) > 40

--en fazla haracam yapandan başlayacak şekilde sıralama

ORDER BY total_spent DESC;

 -- _______________________________________________________________________________________________________________________

--EN ÇOK GELİR GETİREN 10 SANATÇI 

SELECT 

	--sanatçı bilgisi ve adı 
	ar.artist_id,
	ar.name AS artist_name,

	--sanatçınını yer aldığı benzersiz fatura sayısı 
	COUNT(DISTINCT il.invoice_id) AS invoice_count,

	--toplam satılan ürün adedi
	SUM(il.quantity) AS total_quanty,

	--birim fiyat ile satış adedidinden ciro hesaplama 
	SUM(il.unit_price * il.quantity) AS total_revenue 

--satış kalemlerinin başlangıç tablosu olarak alınması 
FROM iceberg.chinook.invoice_line il 

--satılan ürün bilgisi 

INNER JOIN iceberg.chinook.track t 
	ON il.track_id = t.track_id 

--ürünü ait olduğu albüm 
INNER JOIN iceberg.chinook.album a 
	ON t.album_id = a.album_id 

--albümün ait olduğu sanatçı 
INNER JOIN iceberg.chinook.artist ar 
	ON a.artist_id = ar.artist_id 


--sanatçı bazında gruplama 
GROUP BY 
	ar.artist_id, 
	ar.name 

--ciroya göre azalan sıralama 
ORDER BY total_revenue DESC, ar.artist_id 
LIMIT 10 --ilk 10 sanatçı



-- __________________________________________________________________________________

--Her ülkeden en fazla harcama yapan 3 kişiyi listelene 

--blok 1 müşteri bazında toplam harcamayı hesaplama

WITH customer_sales AS(

	SELECT 
		c.customer_id,
		CONCAT(c.first_name,' ',c.last_name) AS customer_name,
		c.country,
		SUM(i.total) AS total_spent
	FROM iceberg.chinook.customer c

	INNER JOIN iceberg.chinook.invoice i
		ON c.customer_id = i.customer_id

	GROUP BY 
		c.customer_id, 
		c.first_name,
		c.last_name,
		c.country

),

--2 CTE her ülkenin müşterilerini kendi içinde sıralama 

ranked_customers AS (

	SELECT 
		customer_id,
		customer_name,
		country,
		total_spent,

		-- her ülke için sıralama yapma 
		ROW_NUMBER() OVER(
				PARTITION BY country
				ORDER BY total_spent DESC, customer_id
		) AS country_rank
		
	FROM customer_sales

)


--her ülkenin ilk 3 müşterisini bulma

SELECT 
	country,
	customer_name,
	total_spent,
	country_rank
FROM ranked_customers

WHERE country_rank<= 3

ORDER BY country,country_rank

		
--________________________________________________________________________________

--AYLIK BÜYÜME ve KÜMÜLATİF SATIŞ ANALİZİ 

--faturayu ay seviyesinde tutabilmek için with bloğu 

WITH monthly_sales AS(
	SELECT 
		DATE_TRUNC('month',invoice_date) AS sales_month,  --date_trunc aldığı parametre ile tarihi bölümler 

	--ay içindeki tutarları toplayarak toplam ciro hesaplama

		SUM(total) AS monthly_revenue

	FROM iceberg.chinook.invoice


	--aynı ay içindeki faturaları tek grupta toplama
	GROUP BY DATE_TRUNC('month',invoice_date)
	

),

--önceki dönemin cirosunu bulma amaç ilk blok ile mevcut ve öcneki dönemin gelirlerini ssatır bazlı araya getirebilmek

sales_comparison AS(

	SELECT
		sales_month,
		monthly_revenue,

	--LAG a parametre olarak giden kolonun önceki satırdaki değeri gelir 
	LAG(monthly_revenue) OVER(

		--window funciton kapsamını belirler order by ile kronolojik sıralama yapılır 
		ORDER BY sales_month
	)AS previous_revenue

	FROM monthly_sales 
) --fiziksel tablo yerine ilk blok sonucundan okunur.


SELECT 
	sales_month,
	monthly_revenue,
	previous_revenue,

	--yüzdesel büyüme 

	ROUND(
		-- iki dönem arasındaki gelkir farkını hesaplama 
		(monthly_revenue - previous_revenue) * 100.00

		--nullif iki değer eşitse null döndürür 

	    / NULLIF(previous_revenue,0),
	    2
	) AS growth_percentage,
	
	SUM(monthly_revenue) OVER(
		--hesaplamayı geçmişten bugüne tutma
		ORDER BY sales_month

		--rows between hesaplamaya dahil edilecek 
		--unbounded preceding--> ilk satırdan başla 
		--current row -> mevcut satıra kadar ilerle 

		ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW

     ) AS cumulative_revenue 

FROM sales_comparison 

ORDER BY sales_month



--_______________________________________


-- CREATE OR REPLACE VIEW:
-- View yoksa oluşturur, varsa tanımını günceller.
-- Kaynak tabloların içerisindeki verileri değiştirmez.

CREATE OR REPLACE VIEW iceberg.chinook.v_customer_sales AS

SELECT
    -- Müşteri bilgileri
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.country,

    -- Müşterinin toplam fatura sayısı
    COUNT(i.invoice_id) AS invoice_count,

    -- COALESCE: İlk NULL olmayan değeri döndürür.
    -- Alışveriş yapmamış müşterinin cirosunu 0 gösterir.
    COALESCE(SUM(i.total), 0) AS total_revenue,

    -- Ortalama fatura tutarı
    ROUND(AVG(i.total), 2) AS avg_invoice_amount,

    -- MIN: En küçük tarihi yani ilk alışverişi bulur.
    MIN(i.invoice_date) AS first_purchase_date,

    -- MAX: En büyük tarihi yani son alışverişi bulur.
    MAX(i.invoice_date) AS last_purchase_date

FROM iceberg.chinook.customer c

-- Alışveriş yapmamış müşterileri de korumak için LEFT JOIN
LEFT JOIN iceberg.chinook.invoice i
    ON c.customer_id = i.customer_id

-- Her müşteri için tek satır oluşturuyoruz.
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country





-- View içerisindeki hesaplamaları doğruluyoruz.
SELECT
    COUNT(*) AS customer_count,
    SUM(invoice_count) AS total_invoices,
    SUM(total_revenue) AS total_revenue
FROM iceberg.chinook.v_customer_sales