-- =====================================================================
-- 01_veritabani_ve_tablolar.sql
-- Dijital Kanıt Zinciri ve Adli İnceleme Süreç Yönetim Sistemi
-- Veritabanı ve 8 Tablonun (PK, FK, UNIQUE, CHECK, DEFAULT) Oluşturulması
-- =====================================================================
CREATE DATABASE DijitalKanitDB;
GO

USE DijitalKanitDB;
GO

-- 1) Olay Tablosu
CREATE TABLE Olay (
    OlayID          INT IDENTITY(1,1) PRIMARY KEY,
    OlayAdi         NVARCHAR(150) NOT NULL,
    OlayAciklamasi  NVARCHAR(MAX) NULL,
    OlayTarihi      DATETIME NOT NULL,
    KayitTarihi     DATETIME NOT NULL CONSTRAINT DF_Olay_KayitTarihi DEFAULT GETDATE(),
    OlayDurumu      NVARCHAR(30) NOT NULL CONSTRAINT DF_Olay_Durum DEFAULT N'Açık',
    CONSTRAINT CK_Olay_Durum CHECK (OlayDurumu IN (N'Açık', N'İnceleniyor', N'Kapalı'))
);
GO

-- 2) Kanıt Türü Tablosu
CREATE TABLE KanitTuru (
    KanitTuruID     INT IDENTITY(1,1) PRIMARY KEY,
    TurAdi          NVARCHAR(100) NOT NULL CONSTRAINT UQ_KanitTuru_TurAdi UNIQUE,
    Aciklama        NVARCHAR(255) NULL
);
GO

-- 3) Kanıt Tablosu
CREATE TABLE Kanit (
    KanitID         INT IDENTITY(1,1) PRIMARY KEY,
    OlayID          INT NOT NULL,
    KanitTuruID     INT NOT NULL,
    KanitAdi        NVARCHAR(150) NOT NULL,
    DosyaAdi        NVARCHAR(255) NOT NULL,
    DosyaYolu       NVARCHAR(500) NOT NULL,
    DosyaBoyutu     BIGINT NOT NULL,
    SHA256          CHAR(64) NOT NULL,
    EklenmeTarihi   DATETIME NOT NULL CONSTRAINT DF_Kanit_EklenmeTarihi DEFAULT GETDATE(),
    KanitDurumu     NVARCHAR(30) NOT NULL CONSTRAINT DF_Kanit_Durum DEFAULT N'Kayıtlı',
    CONSTRAINT FK_Kanit_Olay FOREIGN KEY (OlayID) REFERENCES Olay(OlayID),
    CONSTRAINT FK_Kanit_KanitTuru FOREIGN KEY (KanitTuruID) REFERENCES KanitTuru(KanitTuruID),
    CONSTRAINT CK_Kanit_DosyaBoyutu CHECK (DosyaBoyutu > 0),
    CONSTRAINT CK_Kanit_SHA256 CHECK (LEN(SHA256) = 64),
    CONSTRAINT CK_Kanit_Durum CHECK (KanitDurumu IN (N'Kayıtlı', N'Teslim Edildi', N'İncelemede', N'Arşivlendi'))
);
GO

-- 4) Personel Görevi Tablosu
CREATE TABLE PersonelGorevi (
    GorevID         INT IDENTITY(1,1) PRIMARY KEY,
    GorevAdi        NVARCHAR(100) NOT NULL CONSTRAINT UQ_PersonelGorevi_GorevAdi UNIQUE,
    Aciklama        NVARCHAR(255) NULL
);
GO

-- 5) Personel Tablosu
CREATE TABLE Personel (
    PersonelID      INT IDENTITY(1,1) PRIMARY KEY,
    GorevID         INT NOT NULL,
    Ad              NVARCHAR(50) NOT NULL,
    Soyad           NVARCHAR(50) NOT NULL,
    Eposta          NVARCHAR(120) NOT NULL CONSTRAINT UQ_Personel_Eposta UNIQUE,
    Telefon         NVARCHAR(20) NULL,
    CONSTRAINT FK_Personel_Gorev FOREIGN KEY (GorevID) REFERENCES PersonelGorevi(GorevID)
);
GO

-- 6) Kanıt Teslim Tablosu
CREATE TABLE KanitTeslim (
    TeslimID         INT IDENTITY(1,1) PRIMARY KEY,
    KanitID          INT NOT NULL,
    TeslimEdenID     INT NOT NULL,
    TeslimAlanID     INT NOT NULL,
    TeslimTarihi     DATETIME NOT NULL CONSTRAINT DF_KanitTeslim_Tarih DEFAULT GETDATE(),
    TeslimAciklamasi NVARCHAR(500) NULL,
    CONSTRAINT FK_KanitTeslim_Kanit FOREIGN KEY (KanitID) REFERENCES Kanit(KanitID),
    CONSTRAINT FK_KanitTeslim_TeslimEden FOREIGN KEY (TeslimEdenID) REFERENCES Personel(PersonelID),
    CONSTRAINT FK_KanitTeslim_TeslimAlan FOREIGN KEY (TeslimAlanID) REFERENCES Personel(PersonelID),
    CONSTRAINT CK_KanitTeslim_FarkliPersonel CHECK (TeslimEdenID <> TeslimAlanID)
);
GO

-- 7) İnceleme Tablosu
CREATE TABLE Inceleme (
    IncelemeID       INT IDENTITY(1,1) PRIMARY KEY,
    KanitID          INT NOT NULL,
    PersonelID       INT NOT NULL,
    IncelemeTarihi   DATETIME NOT NULL CONSTRAINT DF_Inceleme_Tarih DEFAULT GETDATE(),
    IncelemeYontemi  NVARCHAR(150) NOT NULL,
    IncelemeSonucu   NVARCHAR(255) NOT NULL,
    Aciklama         NVARCHAR(MAX) NULL,
    CONSTRAINT FK_Inceleme_Kanit FOREIGN KEY (KanitID) REFERENCES Kanit(KanitID),
    CONSTRAINT FK_Inceleme_Personel FOREIGN KEY (PersonelID) REFERENCES Personel(PersonelID)
);
GO

-- 8) Bütünlük Kontrolü Tablosu
CREATE TABLE ButunlukKontrol (
    KontrolID        INT IDENTITY(1,1) PRIMARY KEY,
    KanitID          INT NOT NULL,
    PersonelID       INT NOT NULL,
    KontrolTarihi    DATETIME NOT NULL CONSTRAINT DF_ButunlukKontrol_Tarih DEFAULT GETDATE(),
    KontrolYontemi   NVARCHAR(20) NOT NULL,
    HesaplananSHA256 CHAR(64) NULL,
    KontrolSonucu    NVARCHAR(30) NOT NULL,
    CONSTRAINT FK_ButunlukKontrol_Kanit FOREIGN KEY (KanitID) REFERENCES Kanit(KanitID),
    CONSTRAINT FK_ButunlukKontrol_Personel FOREIGN KEY (PersonelID) REFERENCES Personel(PersonelID),
    CONSTRAINT CK_ButunlukKontrol_Yontem CHECK (KontrolYontemi IN (N'Manuel', N'Otomatik')),
    CONSTRAINT CK_ButunlukKontrol_Sonuc CHECK (KontrolSonucu IN (N'Eşleşti', N'Eşleşmedi', N'Dosya Bulunamadı')),
    CONSTRAINT CK_ButunlukKontrol_Hash CHECK (HesaplananSHA256 IS NULL OR LEN(HesaplananSHA256) = 64)
);
GO
