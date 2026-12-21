-- =====================================================================
-- 05_trigger_ve_stored_procedure.sql
-- Trigger, Stored Procedure Tanımları ve Test Senaryoları
-- =====================================================================
USE DijitalKanitDB;
GO

CREATE TRIGGER trg_KanitTeslimSonrasiDurumGuncelle
ON KanitTeslim
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE k
    SET k.KanitDurumu = N'Teslim Edildi'
    FROM Kanit k
    INNER JOIN inserted i ON k.KanitID = i.KanitID;
END;
GO

CREATE PROCEDURE sp_KanitTeslimEt
    @KanitID INT,
    @TeslimEdenID INT,
    @TeslimAlanID INT,
    @TeslimAciklamasi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Kanit WHERE KanitID = @KanitID)
    BEGIN
        RAISERROR(N'Hata: Belirtilen KanitID sistemde bulunamadı.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @TeslimEdenID)
    BEGIN
        RAISERROR(N'Hata: Teslim eden personel sistemde bulunamadı.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM Personel WHERE PersonelID = @TeslimAlanID)
    BEGIN
        RAISERROR(N'Hata: Teslim alan personel sistemde bulunamadı.', 16, 1);
        RETURN;
    END

    IF @TeslimEdenID = @TeslimAlanID
    BEGIN
        RAISERROR(N'Hata: Teslim eden ve teslim alan personel aynı kişi olamaz.', 16, 1);
        RETURN;
    END

    INSERT INTO KanitTeslim (KanitID, TeslimEdenID, TeslimAlanID, TeslimAciklamasi)
    VALUES (@KanitID, @TeslimEdenID, @TeslimAlanID, @TeslimAciklamasi);

    PRINT N'Kanıt teslim işlemi başarıyla tamamlandı.';
END;
GO
