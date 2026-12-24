-- 1. ARTIST
-- Sanatçı bilgileri Iceberg'e aktarımı
CREATE TABLE iceberg.chinook.artist
WITH (
    format = 'PARQUET'
)
AS
SELECT
    artist_id,
    name
FROM chinook.public.artist;


-- 2. GENRE
-- Müzik türlerini aktarma 
CREATE TABLE iceberg.chinook.genre
WITH (
    format = 'PARQUET'
)
AS
SELECT
    genre_id,
    name
FROM chinook.public.genre;


-- 3. ALBUM
-- Albüm ve sanatçı ilişkisi aktarma 
CREATE TABLE iceberg.chinook.album
WITH (
    format = 'PARQUET'
)
AS
SELECT
    album_id,
    title,
    artist_id
FROM chinook.public.album;


-- 4. TRACK
-- Analizlerde kullanılacak ürün bilgileri aktarma
CREATE TABLE iceberg.chinook.track
WITH (
    format = 'PARQUET'
)
AS
SELECT
    track_id,
    name,
    album_id,
    genre_id,
    composer,
    milliseconds,
    unit_price
FROM chinook.public.track;


-- 5. INVOICE LINE
-- Fatura kalemlerini ve satış detayları aktarma
CREATE TABLE iceberg.chinook.invoice_line
WITH (
    format = 'PARQUET'
)
AS
SELECT
    invoice_line_id,
    invoice_id,
    track_id,
    unit_price,
    quantity
FROM chinook.public.invoice_line;