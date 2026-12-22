--iceberg tablolarının isimlerini ve metadata adreslerini tutar

--IF NOT EXISTS tablo varsa oluşturmaz yoksa oluşturur.

CREATE TABLE IF NOt EXISTS iceberg_tables(
    catalog_name VARCHAR (255) NOT NULL, --catalog adı
    table_namespace VARCHAR(255) NOT NULL, --tablonun ait olduğu schema 
    table_name VARCHAR(255) NOT NULL , --tablo adı
    metadata_location VARCHAR(1000) , --metadata dosya yolu
    previous_metadata_location VARCHAR(1000) , --onceki metadata dosyasının adresi
    iceberg_type VARCHAR(5), --tablo/görünüm türü

    --aynı catalog ve schemada aynı tablo adı tekrar etmesin diye tekillik

    PRIMARY KEY(catalog_name, table_namespace,table_name)
);

--Namespace (tabloların grupladığı şema) özelliklerini tutar

CREATE TABLE IF NOT EXISTS iceberg_namespace_properties (

    catalog_name VARCHAR(255) NOT NULL, --catalog adı
    namespace VARCHAR(255) NOT NULL, --şema adı
    property_key VARCHAR(255) NOT NULL, --ayarın adı
    property_value VARCHAR(1000), -- ayarın değeri


     --aynı catalog ve schemada aynı tablo adı tekrar etmesin diye tekillik
    PRIMARY KEY (catalog_name, namespace, property_key )
);

