-- =====================================================================
-- 06_transaction_testleri.sql
-- Atomik Transaction Yönetimi (COMMIT ve ROLLBACK Test Senaryoları)
-- =====================================================================
USE DijitalKanitDB;
GO

-- 1) BAŞARILI SENARYO (COMMIT)
BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO KanitTeslim (KanitID, TeslimEdenID, TeslimAlanID, TeslimAciklamasi)
    VALUES (3, 3, 2, N'Transaction COMMIT testi: inceleme için teslim.');

    INSERT INTO Inceleme (KanitID, PersonelID, IncelemeYontemi, IncelemeSonucu, Aciklama)
    VALUES (3, 2, N'Disk İmajı İncelemesi', N'İnceleme başlatıldı', N'Transaction testi.');

    UPDATE Kanit
    SET KanitDurumu = N'İncelemede'
    WHERE KanitID = 3;

    COMMIT TRANSACTION;
    PRINT N'BAŞARILI: Tüm işlemler COMMIT ile veritabanına kalıcı olarak kaydedildi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    PRINT N'HATA: ' + ERROR_MESSAGE();
END CATCH;
GO

-- 2) HATA SENARYOSU (ROLLBACK)
BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO KanitTeslim (KanitID, TeslimEdenID, TeslimAlanID, TeslimAciklamasi)
    VALUES (3, 2, 1, N'ROLLBACK testi: bu kayıt geri alınmalı!');

    -- Bilerek geçersiz PersonelID (999) verilerek FK hatası tetiklenir
    INSERT INTO Inceleme (KanitID, PersonelID, IncelemeYontemi, IncelemeSonucu, Aciklama)
    VALUES (3, 999, N'Hatalı İnceleme', N'Kaydedilmemeli', N'FK hatası oluşturur.');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    PRINT N'ROLLBACK UYGULANDI: Hata oluştuğu için 1. işlem dahil tüm değişiklikler geri alındı.';
    PRINT N'Hata Detayı: ' + ERROR_MESSAGE();
END CATCH;
GO
