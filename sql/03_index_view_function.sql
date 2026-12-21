-- =====================================================================
-- 03_index_view_function.sql
-- INDEX, VIEW ve Scalar FUNCTION Tanımları
-- =====================================================================
USE DijitalKanitDB;
GO

CREATE INDEX IX_Kanit_OlayID ON Kanit(OlayID);
CREATE INDEX IX_Kanit_SHA256 ON Kanit(SHA256);
CREATE INDEX IX_KanitTeslim_KanitID ON KanitTeslim(KanitID);
GO

CREATE VIEW vw_OlayKanitDetay AS
SELECT
    o.OlayID,
    o.OlayAdi,
    o.OlayDurumu,
    k.KanitID,
    k.KanitAdi,
    kt.TurAdi AS KanitTuru,
    k.DosyaAdi,
    k.DosyaBoyutu,
    k.SHA256,
    k.KanitDurumu
FROM Olay o
INNER JOIN Kanit k ON o.OlayID = k.OlayID
INNER JOIN KanitTuru kt ON k.KanitTuruID = kt.KanitTuruID;
GO

CREATE FUNCTION dbo.fn_KanitSonButunlukDurumu (@KanitID INT)
RETURNS NVARCHAR(30)
AS
BEGIN
    DECLARE @Sonuc NVARCHAR(30);

    SELECT TOP 1 @Sonuc = KontrolSonucu
    FROM ButunlukKontrol
    WHERE KanitID = @KanitID
    ORDER BY KontrolTarihi DESC, KontrolID DESC;

    RETURN ISNULL(@Sonuc, N'Kontrol Edilmedi');
END;
GO
