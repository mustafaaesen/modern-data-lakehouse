--doğrulama sorgusu

WITH source_counts AS(

    SELECT 'artist' AS table_name, COUNT(*) AS row_count 
    FROM chinook.public.artist

    UNION ALL 

    SELECT 'genre', COUNT(*)
    FROM chinook.public.genre 

    UNION ALL 

    SELECT 'album', COUNT(*)
    FROM chinook.public.album

    UNION ALL  

    SELECT 'track', COUNT(*)
    FROM chinook.public.track

    UNION ALL 

    SELECT 'invoice_line', COUNT(*)
    FROM chinook.public.invoice_line 


),

--hedef tabloların kayıt sayılarını toplama

target_counts AS(

    SELECT 'artist' AS table_name, COUNT(*) AS row_count
    FROM iceberg.chinook.artist

    UNION ALL

    SELECT 'genre', COUNT(*)
    FROM iceberg.chinook.genre

    UNION ALL

    SELECT 'album', COUNT(*)
    FROM iceberg.chinook.album

    UNION ALL

    SELECT 'track', COUNT(*)
    FROM iceberg.chinook.track

    UNION ALL

    SELECT 'invoice_line', COUNT(*)
    FROM iceberg.chinook.invoice_line 
)


--kayank ve hedef sonuçlarınınn karşılaştırılması 

SELECT 

    s.table_name,
    s.row_count AS source_count,
    t.row_count AS target_count,


    --kayot farkı

    s.row_count - t.row_count AS difference,

    --kontrol sonucunu otomatik ilerletme 

    CASE
        WHEN s.row_count = t.row_count THEN 'PASS'
        ELSE 'FAIL'

    END AS validation_status

FROM source_counts s 


--tablo isimleri üzerindne eşleştirme 

INNER JOIN target_counts t 

    ON s.table_name = t.table_name 

ORDER BY s.table_name;



--referential integrity check 
--ilişkişel bütünlük kontrolleri tablodaki kayıtlar diğer tabloda karşılıkları ilişkili oldukları kayıtlar var mı ve tammmı kontrolü yapılır



--faturası olmayan satış kalemleri

SELECT 
    'invoice_line -> invoice' AS releationship,
    COUNT(*) AS orphan_count 
FROM iceberg.chinook.invoice_line il 
LEFT JOIN iceberg.chinook.invoice i 
    ON il.invoice_id = i.invoice_id 
WHERE i.invoice_id IS NULL 

UNION ALL 

--ürünü olmayan satış kalemleri kontrolü 

SELECT 
    'invoice_line -> track',
    COUNT(*) 
FROM iceberg.chinook.invoice_line il 
LEFT JOIN iceberg.chinook.track t  
    ON il.track_id=t.track_id
WHERE t.track_id IS NULL


UNION ALL 

--albüm karşılığı olmayan ürünler 

SELECT 
    'track -> album',
    COUNT(*)
FROM iceberg.chinook.track t
LEFT JOIN iceberg.chinook.album a 
    ON t.album_id = a.album_id
WHERE a.album_id IS NULL 
    AND t.album_id IS NOT NULL 

UNION ALL 

--müzik türü karşılığı olmayan ürünler 

SELECT 
    'track->genre',
    COUNT(*)
FROM iceberg.chinook.track t 
LEFT JOIN iceberg.chinook.genre g
    ON t.genre_id = g.genre_id 
WHERE g.genre_id IS NULL 
    AND t.genre_id IS NOT NULL 


UNION ALL 


--sanatçısı olmayan ürünler 

SELECT 
    'album->artist',
    COUNT(*)
FROM iceberg.chinook.album a 
LEFT JOIN iceberg.chinook.artist ar 
    ON a.artist_id= ar.artist_id
WHERE ar.artist_id IS NULL;




-- DATA CONSISTENCY CHECK
-- Kaynak ve hedef içeriklerinin karşılaştırılması

--EXCEPT ve EXCEPT ALL ile kayanktaki farklılıkları bulma 
--EXCEPT ->kaynaktaki farkklılıkları bulur kadlırır
-->EXCEPT ALL kayıtların tkerar sayılarına bakarak farklıları bulur kaynakta 3 hedefte 2 olabilir 


SELECT 'artist' AS table_name, COUNT(*) AS dirrence_count
FROM(
    SELECT artist_id,name 
    FROM chinook.public.artist 
    EXCEPT ALL 
    SELECT artist_id, name 
    FROM iceberg.chinook.artist 

)diff 

UNION ALL 

SELECT 'genre',  COUNT(*)
FROM(
    SELECT genre_id, name 
    FROM chinook.public.genre 
    EXCEPT ALL 
    SELECT genre_id, name 
    FROM iceberg.chinook.genre 
)diff

UNION ALL 

SELECT 'album',  COUNT(*)
FROM(
    SELECT album_id,title,artist_id
    FROM chinook.public.album
    EXCEPT ALL 
    SELECT  album_id,title,artist_id
    FROM iceberg.chinook.album
)diff

UNION ALL 


SELECT 'track', COUNT(*) 
FROM(
    SELECT track_id, name, album_id, genre_id,
           composer, milliseconds, unit_price
    FROM chinook.public.track 
    EXCEPT ALL 
    SELECT track_id, name, album_id, genre_id,
           composer, milliseconds, unit_price
    FROM iceberg.chinook.track 
)diff

UNION ALL 

SELECT 'invoice_line', COUNT(*)
FROM(
    SELECT invoice_line_id, invoice_id, track_id,
           unit_price, quantity
    FROM chinook.public.invoice_line
    EXCEPT ALL 
    SELECT invoice_line_id, invoice_id, track_id,
           unit_price, quantity
    FROM iceberg.chinook.invoice_line
)diff;
