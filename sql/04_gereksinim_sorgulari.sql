-- =====================================================================
-- 04_gereksinim_sorgulari.sql
-- Fonksiyonel Gereksinimlere Yönelik SELECT, JOIN, SUBQUERY, UPDATE, DELETE
-- =====================================================================
USE DijitalKanitDB;
GO

-- Sorgu 1 (FR-02, FR-04): View ve Function ile tüm kanıtları ve son hash durumunu listeleme
SELECT
    OlayAdi,
    KanitAdi,
    KanitTuru,
    KanitDurumu,
    dbo.fn_KanitSonButunlukDurumu(KanitID) AS SonButunlukDurumu
FROM vw_OlayKanitDetay;

-- Sorgu 2 (FR-07, FR-11): Bir kanıtın teslim zinciri (Aynı Personel tablosuna 2 kez JOIN)
SELECT
    k.KanitAdi,
    p1.Ad + N' ' + p1.Soyad AS TeslimEden,
    p2.Ad + N' ' + p2.Soyad AS TeslimAlan,
    t.TeslimTarihi,
    t.TeslimAciklamasi
FROM KanitTeslim t
INNER JOIN Kanit k ON t.KanitID = k.KanitID
INNER JOIN Personel p1 ON t.TeslimEdenID = p1.PersonelID
INNER JOIN Personel p2 ON t.TeslimAlanID = p2.PersonelID
ORDER BY t.TeslimTarihi;

-- Sorgu 3 (FR-13 - Alt Sorgu): Ortalama dosya boyutundan büyük kanıtları bulma
SELECT KanitID, KanitAdi, DosyaAdi, DosyaBoyutu
FROM Kanit
WHERE DosyaBoyutu > (SELECT AVG(DosyaBoyutu) FROM Kanit);

-- Sorgu 4 (FR-13 - Alt Sorgu): Bütünlük kontrolünde 'Eşleşmedi' uyarısı almış kanıtlar
SELECT KanitID, KanitAdi, DosyaAdi, KanitDurumu
FROM Kanit
WHERE KanitID IN (
    SELECT KanitID
    FROM ButunlukKontrol
    WHERE KontrolSonucu = N'Eşleşmedi'
);

-- Sorgu 5 (FR-14 - Raporlama): Her olayın toplam kanıt sayısı ve toplam dosya boyutu
SELECT
    o.OlayAdi,
    o.OlayDurumu,
    COUNT(k.KanitID) AS KanitSayisi,
    ISNULL(SUM(k.DosyaBoyutu), 0) AS ToplamBoyutByte
FROM Olay o
LEFT JOIN Kanit k ON o.OlayID = k.OlayID
GROUP BY o.OlayAdi, o.OlayDurumu;

-- Sorgu 6 (FR-12 - UPDATE): Olay durumunu güncelleme
UPDATE Olay
SET OlayDurumu = N'İnceleniyor'
WHERE OlayID = 2;

-- Sorgu 7 (DELETE): Geçici bir kanıt türü ekleyip silme (FK ihlali olmadan)
INSERT INTO KanitTuru (TurAdi, Aciklama) VALUES (N'Geçici Test Türü', N'Silme testi');
DELETE FROM KanitTuru WHERE TurAdi = N'Geçici Test Türü';
GO
