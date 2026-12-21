-- =====================================================================
-- 02_ornek_veriler.sql
-- Tüm Tablolar İçin Örnek Veri Ekleme Komutları (INSERT)
-- =====================================================================
USE DijitalKanitDB;
GO

INSERT INTO PersonelGorevi (GorevAdi, Aciklama) VALUES
(N'Adli Bilişim Uzmanı', N'Dijital kanıtlar üzerinde teknik adli inceleme yapar.'),
(N'Kanıt Sorumlusu', N'Kanıtların kayıt, muhafaza ve teslim süreçlerini yönetir.'),
(N'Sistem Yöneticisi', N'Sistem ve veritabanı sürekliliğinden sorumludur.');

INSERT INTO Personel (GorevID, Ad, Soyad, Eposta, Telefon) VALUES
(2, N'Ahmet', N'Yılmaz', N'ahmet.yilmaz@kurum.gov.tr', N'05321112233'),
(1, N'Elif',  N'Demir',  N'elif.demir@kurum.gov.tr',   N'05332223344'),
(1, N'Mehmet',N'Kaya',   N'mehmet.kaya@kurum.gov.tr',  N'05343334455'),
(3, N'Zeynep',N'Çelik',  N'zeynep.celik@kurum.gov.tr', N'05354445566');

INSERT INTO KanitTuru (TurAdi, Aciklama) VALUES
(N'Disk İmajı', N'Sabit disk veya sunucu imaj dosyaları (.E01, .dd)'),
(N'USB Bellek', N'Taşınabilir bellek imajları'),
(N'Ağ Kaydı',   N'Ağ trafiği paket yakalama dosyaları (.pcap)'),
(N'RAM Dökümü', N'Uçucu bellek (RAM) döküm dosyaları (.raw)');

INSERT INTO Olay (OlayAdi, OlayAciklamasi, OlayTarihi, OlayDurumu) VALUES
(N'Şüpheli USB Veri Aktarımı', N'Muhasebe bilgisayarından mesai dışı yüksek boyutlu veri kopyalanması.', '2026-12-01 21:30:00', N'İnceleniyor'),
(N'Fidye Yazılımı Şüphesi',    N'Dosya sunucusunda olağandışı dosya şifreleme girişimi tespit edildi.', '2026-12-05 09:15:00', N'Açık'),
(N'Yetkisiz Sunucu Erişimi',   N'Yönetici hesabıyla yurt dışı IP adresinden oturum açıldı.',           '2026-11-20 03:40:00', N'Kapalı');

INSERT INTO Kanit (OlayID, KanitTuruID, KanitAdi, DosyaAdi, DosyaYolu, DosyaBoyutu, SHA256, KanitDurumu) VALUES
(1, 2, N'Muhasebe USB İmajı',  N'usb_imaj.E01',   N'C:\Kanitlar\usb_imaj.E01',   2147483648, 'a3f5c8e912b4d6708192a3b4c5d6e7f8091a2b3c4d5e6f708192a3b4c5d6e7f8', N'İncelemede'),
(1, 3, N'Olay Anı Ağ Trafiği', N'ag_trafigi.pcap',N'C:\Kanitlar\ag_trafigi.pcap', 524288000, 'b7d2e4f601a3c5e7890b1d2f3a4c5e60718293a4b5c6d7e8f901a2b3c4d5e6f7', N'Teslim Edildi'),
(2, 1, N'Dosya Sunucusu İmajı',N'srv01_disk.dd',  N'C:\Kanitlar\srv01_disk.dd',  5368709120, 'c9e1f3a524b6d8013579bdf02468ace113579bdf02468ace113579bdf02468ac', N'Kayıtlı'),
(3, 4, N'Sunucu RAM Dökümü',   N'memdump.raw',    N'C:\Kanitlar\memdump.raw',    1073741824, 'd4f6a8c01357924680ace13579bdf24680ace13579bdf24680ace13579bdf246', N'Arşivlendi');

INSERT INTO KanitTeslim (KanitID, TeslimEdenID, TeslimAlanID, TeslimTarihi, TeslimAciklamasi) VALUES
(1, 1, 2, '2026-12-02 10:00:00', N'Adli inceleme için mühürlü torbada teslim edildi.'),
(2, 1, 3, '2026-12-02 11:30:00', N'Ağ analizi için teslim edildi.'),
(4, 1, 2, '2026-11-21 09:00:00', N'RAM analizi için teslim edildi.'),
(4, 2, 1, '2026-11-25 16:00:00', N'İnceleme tamamlandı, arşive iade edildi.');

INSERT INTO Inceleme (KanitID, PersonelID, IncelemeTarihi, IncelemeYontemi, IncelemeSonucu, Aciklama) VALUES
(1, 2, '2026-12-03 14:00:00', N'Dosya Sistemi ve Zaman Çizelgesi Analizi', N'Silinmiş 14 finans dosyası kurtarıldı.', N'FTK Imager çıktısı doğrulandı.'),
(4, 2, '2026-11-23 11:20:00', N'Bellek Süreç Analizi', N'Yetkisiz uzak masaüstü oturumu doğrulandı.', N'Şüpheli IP kayıt altına alındı.');

INSERT INTO ButunlukKontrol (KanitID, PersonelID, KontrolTarihi, KontrolYontemi, HesaplananSHA256, KontrolSonucu) VALUES
(1, 2, '2026-12-03 13:45:00', N'Otomatik', 'a3f5c8e912b4d6708192a3b4c5d6e7f8091a2b3c4d5e6f708192a3b4c5d6e7f8', N'Eşleşti'),
(2, 3, '2026-12-04 09:10:00', N'Manuel',   'ffffffff12b4d6708192a3b4c5d6e7f8091a2b3c4d5e6f708192a3b4c5d6e7f8', N'Eşleşmedi'),
(3, 1, '2026-12-06 10:00:00', N'Otomatik', NULL, N'Dosya Bulunamadı');
GO
