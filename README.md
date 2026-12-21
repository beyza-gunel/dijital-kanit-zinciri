# Dijital Kanıt Zinciri ve Adli İnceleme Süreç Yönetim Sistemi

**Ders:** BMÜ329 Veri Tabanı Sistemleri (Fırat Üniversitesi — Bilgisayar Mühendisliği)  
**Veritabanı:** Microsoft SQL Server 2022 Express (`DijitalKanitDB`)  
**Teknolojiler:** SQL Server, ASP.NET Core Web API (C#), HTML / CSS / JavaScript

## Proje Amacı
Siber olaylar kapsamında elde edilen dijital kanıtların kayıt altına alınması, teslim zincirinin takip edilmesi, adli inceleme kayıtlarının tutulması ve dosya bütünlüğünün SHA-256 algoritmasıyla (manuel ve otomatik) doğrulanması için geliştirilen ilişkisel veritabanı destekli yönetim sistemidir.

## Klasör Yapısı
- `diyagramlar/` — Varlık-İlişki (E-R) diyagramı (`.png` ve düzenlenebilir `.drawio`)
- `sql/` — SQL Server kurulum, örnek veri, sorgu, görünüm, fonksiyon, saklı yordam, tetikleyici ve transaction script dosyaları
  - `01_veritabani_ve_tablolar.sql`
  - `02_ornek_veriler.sql`
  - `03_index_view_function.sql`
  - `04_gereksinim_sorgulari.sql`
  - `05_trigger_ve_stored_procedure.sql`
  - `06_transaction_testleri.sql`
- `api/` — Web API projesi *(eklenecek)*
- `frontend/` — Web arayüzü *(eklenecek)*
