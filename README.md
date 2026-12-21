# Dijital Kanıt Zinciri ve Adli İnceleme Süreç Yönetim Sistemi

**Ders:** BMÜ329 Veri Tabanı Sistemleri (Fırat Üniversitesi — Bilgisayar Mühendisliği)  
**Veritabanı:** Microsoft SQL Server 2022 Express (`DijitalKanitDB`)  
**Teknolojiler:** SQL Server, C# / ASP.NET Core 8 Web API, HTML / CSS / JavaScript

## Proje Amacı
Siber olaylar kapsamında elde edilen dijital kanıtların kayıt altına alınması, teslim zincirinin (Chain of Custody) takip edilmesi, adli incelemelerin yönetilmesi ve dosya bütünlüğünün SHA-256 algoritmasıyla (manuel ve otomatik) doğrulanması için geliştirilen ilişkisel veritabanı destekli yönetim sistemidir.

## Klasör Yapısı
- `diyagramlar/` — Varlık-İlişki (E-R) diyagramı (`ER_Diyagrami.png` ve düzenlenebilir `ER_Diyagrami.drawio`)
- `sql/` — SQL Server kurulum, örnek veri, sorgu, görünüm, fonksiyon, saklı yordam, tetikleyici ve transaction script dosyaları:
  - `01_veritabani_ve_tablolar.sql`
  - `02_ornek_veriler.sql`
  - `03_index_view_function.sql`
  - `04_gereksinim_sorgulari.sql`
  - `05_trigger_ve_stored_procedure.sql`
  - `06_transaction_testleri.sql`
- `api/` — ASP.NET Core 8 Minimal Web API (`Program.cs`) ve web arayüzü (`wwwroot/index.html`)

## Kurulum ve Çalıştırma
1. **Veritabanı:** `sql/` klasöründeki `01`, `02`, `03` ve `05` numaralı scriptleri SSMS üzerinde sırayla çalıştırın (`localhost\SQLEXPRESS`).
2. **Web API ve Arayüz:** Terminalde `api/` klasörüne girip şu komutu çalıştırın:
   ```bash
   dotnet run
