using System.Data;
using System.Security.Cryptography;
using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddCors(o => o.AddDefaultPolicy(p => p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();
app.UseCors();
app.UseDefaultFiles();
app.UseStaticFiles();

const string ConnStr = @"Server=localhost\SQLEXPRESS;Database=DijitalKanitDB;Trusted_Connection=True;TrustServerCertificate=True;";

static async Task<List<Dictionary<string, object?>>> QueryListAsync(string sql, params SqlParameter[] parameters)
{
    var list = new List<Dictionary<string, object?>>();
    await using var con = new SqlConnection(ConnStr);
    await con.OpenAsync();
    await using var cmd = new SqlCommand(sql, con);
    if (parameters.Length > 0) cmd.Parameters.AddRange(parameters);
    await using var reader = await cmd.ExecuteReaderAsync();
    while (await reader.ReadAsync())
    {
        var row = new Dictionary<string, object?>();
        for (int i = 0; i < reader.FieldCount; i++)
            row[reader.GetName(i)] = reader.IsDBNull(i) ? null : reader.GetValue(i);
        list.Add(row);
    }
    return list;
}

// --- 1. GENEL ÖZET & RAPORLAMA (FR-14) ---
app.MapGet("/api/ozet", async () =>
{
    var sayilar = await QueryListAsync(@"
        SELECT
            (SELECT COUNT(*) FROM Olay) AS OlaySayisi,
            (SELECT COUNT(*) FROM Kanit) AS KanitSayisi,
            (SELECT COUNT(*) FROM Personel) AS PersonelSayisi,
            (SELECT COUNT(*) FROM KanitTeslim) AS TeslimSayisi,
            (SELECT COUNT(*) FROM Inceleme) AS IncelemeSayisi,
            (SELECT COUNT(*) FROM ButunlukKontrol) AS KontrolSayisi,
            (SELECT COUNT(*) FROM ButunlukKontrol WHERE KontrolSonucu = N'Eşleşmedi') AS EslesmeyenSayisi
    ");
    var olayRaporu = await QueryListAsync(@"
        SELECT o.OlayID, o.OlayAdi, o.OlayDurumu,
               COUNT(k.KanitID) AS KanitSayisi,
               ISNULL(SUM(k.DosyaBoyutu), 0) AS ToplamBoyut
        FROM Olay o
        LEFT JOIN Kanit k ON o.OlayID = k.OlayID
        GROUP BY o.OlayID, o.OlayAdi, o.OlayDurumu
        ORDER BY o.OlayID DESC
    ");
    return Results.Ok(new { sayilar = sayilar.FirstOrDefault(), olayRaporu });
});

// --- 2. OLAYLAR (FR-01, FR-02, FR-12, FR-13) ---
app.MapGet("/api/olaylar", async (string? ara) =>
{
    var sql = @"SELECT OlayID, OlayAdi, OlayAciklamasi, OlayTarihi, KayitTarihi, OlayDurumu
                FROM Olay
                WHERE (@ara IS NULL OR OlayAdi LIKE N'%' + @ara + N'%' OR OlayDurumu LIKE N'%' + @ara + N'%')
                ORDER BY OlayID DESC";
    return Results.Ok(await QueryListAsync(sql, new SqlParameter("@ara", (object?)ara ?? DBNull.Value)));
});

app.MapPost("/api/olaylar", async (OlayCreateDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand(@"
            INSERT INTO Olay (OlayAdi, OlayAciklamasi, OlayTarihi, OlayDurumu)
            VALUES (@Adi, @Aciklama, @Tarih, @Durum)", con);
        cmd.Parameters.AddWithValue("@Adi", dto.OlayAdi);
        cmd.Parameters.AddWithValue("@Aciklama", (object?)dto.OlayAciklamasi ?? DBNull.Value);
        cmd.Parameters.AddWithValue("@Tarih", dto.OlayTarihi);
        cmd.Parameters.AddWithValue("@Durum", string.IsNullOrWhiteSpace(dto.OlayDurumu) ? "Açık" : dto.OlayDurumu);
        await cmd.ExecuteNonQueryAsync();
        return Results.Ok(new { mesaj = "Olay başarıyla eklendi." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

app.MapPut("/api/olaylar/{id:int}/durum", async (int id, DurumDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand("UPDATE Olay SET OlayDurumu = @Durum WHERE OlayID = @Id", con);
        cmd.Parameters.AddWithValue("@Durum", dto.Durum);
        cmd.Parameters.AddWithValue("@Id", id);
        int affected = await cmd.ExecuteNonQueryAsync();
        return affected > 0 ? Results.Ok(new { mesaj = "Olay durumu güncellendi." }) : Results.NotFound(new { hata = "Olay bulunamadı." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

app.MapDelete("/api/olaylar/{id:int}", async (int id) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand("DELETE FROM Olay WHERE OlayID = @Id", con);
        cmd.Parameters.AddWithValue("@Id", id);
        int affected = await cmd.ExecuteNonQueryAsync();
        return affected > 0 ? Results.Ok(new { mesaj = "Olay silindi." }) : Results.NotFound(new { hata = "Olay bulunamadı." });
    }
    catch (SqlException ex)
    {
        return Results.BadRequest(new { hata = "Bu olaya bağlı dijital kanıtlar olduğu için silinemez. (" + ex.Message + ")" });
    }
});

// --- 3. KANIT TÜRLERİ & DİJİTAL KANITLAR (FR-03, FR-04, FR-09, FR-12) ---
app.MapGet("/api/kanit-turleri", async () =>
    Results.Ok(await QueryListAsync("SELECT KanitTuruID, TurAdi, Aciklama FROM KanitTuru ORDER BY TurAdi")));

app.MapGet("/api/kanitlar", async (string? ara) =>
{
    var sql = @"
        SELECT v.KanitID, v.OlayID, v.OlayAdi, v.KanitAdi, v.KanitTuru,
               v.DosyaAdi, k.DosyaYolu, v.DosyaBoyutu, v.SHA256, k.EklenmeTarihi,
               v.KanitDurumu,
               dbo.fn_KanitSonButunlukDurumu(v.KanitID) AS SonButunlukDurumu
        FROM vw_OlayKanitDetay v
        INNER JOIN Kanit k ON v.KanitID = k.KanitID
        WHERE (@ara IS NULL OR v.KanitAdi LIKE N'%' + @ara + N'%' OR v.OlayAdi LIKE N'%' + @ara + N'%' OR v.DosyaAdi LIKE N'%' + @ara + N'%')
        ORDER BY v.KanitID DESC";
    return Results.Ok(await QueryListAsync(sql, new SqlParameter("@ara", (object?)ara ?? DBNull.Value)));
});

app.MapPost("/api/kanitlar", async (KanitCreateDto dto) =>
{
    try
    {
        string sha = dto.SHA256?.Trim() ?? "";
        long boyut = dto.DosyaBoyutu;
        string dosyaAdi = dto.DosyaAdi?.Trim() ?? "";

        // Eğer kullanıcı SHA256 boş bıraktıysa ve dosya diskte varsa otomatik hesapla
        if (string.IsNullOrWhiteSpace(sha) && File.Exists(dto.DosyaYolu))
        {
            var fi = new FileInfo(dto.DosyaYolu);
            if (boyut <= 0) boyut = fi.Length > 0 ? fi.Length : 1;
            if (string.IsNullOrWhiteSpace(dosyaAdi)) dosyaAdi = fi.Name;
            await using var fs = File.OpenRead(dto.DosyaYolu);
            var hashBytes = await SHA256.HashDataAsync(fs);
            sha = Convert.ToHexString(hashBytes).ToLowerInvariant();
        }

        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand(@"
            INSERT INTO Kanit (OlayID, KanitTuruID, KanitAdi, DosyaAdi, DosyaYolu, DosyaBoyutu, SHA256, KanitDurumu)
            VALUES (@OlayID, @TurID, @KanitAdi, @DosyaAdi, @DosyaYolu, @Boyut, @SHA256, @Durum)", con);
        cmd.Parameters.AddWithValue("@OlayID", dto.OlayID);
        cmd.Parameters.AddWithValue("@TurID", dto.KanitTuruID);
        cmd.Parameters.AddWithValue("@KanitAdi", dto.KanitAdi);
        cmd.Parameters.AddWithValue("@DosyaAdi", dosyaAdi);
        cmd.Parameters.AddWithValue("@DosyaYolu", dto.DosyaYolu);
        cmd.Parameters.AddWithValue("@Boyut", boyut);
        cmd.Parameters.AddWithValue("@SHA256", sha);
        cmd.Parameters.AddWithValue("@Durum", string.IsNullOrWhiteSpace(dto.KanitDurumu) ? "Kayıtlı" : dto.KanitDurumu);
        await cmd.ExecuteNonQueryAsync();
        return Results.Ok(new { mesaj = "Dijital kanıt eklendi.", hesaplananSha256 = sha });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

app.MapPut("/api/kanitlar/{id:int}/durum", async (int id, DurumDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand("UPDATE Kanit SET KanitDurumu = @Durum WHERE KanitID = @Id", con);
        cmd.Parameters.AddWithValue("@Durum", dto.Durum);
        cmd.Parameters.AddWithValue("@Id", id);
        int affected = await cmd.ExecuteNonQueryAsync();
        return affected > 0 ? Results.Ok(new { mesaj = "Kanıt durumu güncellendi." }) : Results.NotFound(new { hata = "Kanıt bulunamadı." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

// --- 4. PERSONEL & GÖREVLER (FR-05) ---
app.MapGet("/api/gorevler", async () =>
    Results.Ok(await QueryListAsync("SELECT GorevID, GorevAdi, Aciklama FROM PersonelGorevi ORDER BY GorevID")));

app.MapGet("/api/personeller", async () =>
    Results.Ok(await QueryListAsync(@"
        SELECT p.PersonelID, p.Ad, p.Soyad, p.Eposta, p.Telefon, g.GorevID, g.GorevAdi
        FROM Personel p
        INNER JOIN PersonelGorevi g ON p.GorevID = g.GorevID
        ORDER BY p.PersonelID DESC")));

app.MapPost("/api/personeller", async (PersonelCreateDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand(@"
            INSERT INTO Personel (GorevID, Ad, Soyad, Eposta, Telefon)
            VALUES (@GorevID, @Ad, @Soyad, @Eposta, @Telefon)", con);
        cmd.Parameters.AddWithValue("@GorevID", dto.GorevID);
        cmd.Parameters.AddWithValue("@Ad", dto.Ad);
        cmd.Parameters.AddWithValue("@Soyad", dto.Soyad);
        cmd.Parameters.AddWithValue("@Eposta", dto.Eposta);
        cmd.Parameters.AddWithValue("@Telefon", (object?)dto.Telefon ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync();
        return Results.Ok(new { mesaj = "Personel kaydedildi." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

// --- 5. KANIT TESLİM ZİNCİRİ (FR-06, FR-07, FR-11 — Stored Procedure + Trigger) ---
app.MapGet("/api/teslimler", async () =>
    Results.Ok(await QueryListAsync(@"
        SELECT t.TeslimID, t.KanitID, k.KanitAdi,
               p1.Ad + N' ' + p1.Soyad AS TeslimEden,
               p2.Ad + N' ' + p2.Soyad AS TeslimAlan,
               t.TeslimTarihi, t.TeslimAciklamasi
        FROM KanitTeslim t
        INNER JOIN Kanit k ON t.KanitID = k.KanitID
        INNER JOIN Personel p1 ON t.TeslimEdenID = p1.PersonelID
        INNER JOIN Personel p2 ON t.TeslimAlanID = p2.PersonelID
        ORDER BY t.TeslimTarihi DESC, t.TeslimID DESC")));

app.MapPost("/api/teslimler", async (TeslimCreateDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand("sp_KanitTeslimEt", con) { CommandType = CommandType.StoredProcedure };
        cmd.Parameters.AddWithValue("@KanitID", dto.KanitID);
        cmd.Parameters.AddWithValue("@TeslimEdenID", dto.TeslimEdenID);
        cmd.Parameters.AddWithValue("@TeslimAlanID", dto.TeslimAlanID);
        cmd.Parameters.AddWithValue("@TeslimAciklamasi", (object?)dto.TeslimAciklamasi ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync();
        return Results.Ok(new { mesaj = "Teslim kaydı Stored Procedure ile eklendi ve kanıt durumu Trigger ile güncellendi." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

// --- 6. ADLİ İNCELEMELER (FR-08, FR-11) ---
app.MapGet("/api/incelemeler", async () =>
    Results.Ok(await QueryListAsync(@"
        SELECT i.IncelemeID, i.KanitID, k.KanitAdi,
               p.Ad + N' ' + p.Soyad AS PersonelAdSoyad,
               i.IncelemeTarihi, i.IncelemeYontemi, i.IncelemeSonucu, i.Aciklama
        FROM Inceleme i
        INNER JOIN Kanit k ON i.KanitID = k.KanitID
        INNER JOIN Personel p ON i.PersonelID = p.PersonelID
        ORDER BY i.IncelemeTarihi DESC, i.IncelemeID DESC")));

app.MapPost("/api/incelemeler", async (IncelemeCreateDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();
        await using var cmd = new SqlCommand(@"
            INSERT INTO Inceleme (KanitID, PersonelID, IncelemeYontemi, IncelemeSonucu, Aciklama)
            VALUES (@KanitID, @PersonelID, @Yontem, @Sonuc, @Aciklama)", con);
        cmd.Parameters.AddWithValue("@KanitID", dto.KanitID);
        cmd.Parameters.AddWithValue("@PersonelID", dto.PersonelID);
        cmd.Parameters.AddWithValue("@Yontem", dto.IncelemeYontemi);
        cmd.Parameters.AddWithValue("@Sonuc", dto.IncelemeSonucu);
        cmd.Parameters.AddWithValue("@Aciklama", (object?)dto.Aciklama ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync();
        return Results.Ok(new { mesaj = "İnceleme kaydı eklendi." });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

// --- 7. SHA-256 BÜTÜNLÜK KONTROLÜ — MANUEL VE OTOMATİK (FR-10) ---
app.MapGet("/api/butunluk", async () =>
    Results.Ok(await QueryListAsync(@"
        SELECT b.KontrolID, b.KanitID, k.KanitAdi, k.SHA256 AS KayitliSHA256,
               p.Ad + N' ' + p.Soyad AS PersonelAdSoyad,
               b.KontrolTarihi, b.KontrolYontemi, b.HesaplananSHA256, b.KontrolSonucu
        FROM ButunlukKontrol b
        INNER JOIN Kanit k ON b.KanitID = k.KanitID
        INNER JOIN Personel p ON b.PersonelID = p.PersonelID
        ORDER BY b.KontrolTarihi DESC, b.KontrolID DESC")));

app.MapPost("/api/butunluk/manuel", async (ManuelKontrolDto dto) =>
{
    try
    {
        var girilen = dto.GirilenSHA256.Trim().ToLowerInvariant();
        if (girilen.Length != 64)
            return Results.BadRequest(new { hata = "SHA-256 değeri tam 64 karakter olmalıdır." });

        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();

        string? kayitli = null;
        await using (var getCmd = new SqlCommand("SELECT SHA256 FROM Kanit WHERE KanitID = @Id", con))
        {
            getCmd.Parameters.AddWithValue("@Id", dto.KanitID);
            kayitli = (await getCmd.ExecuteScalarAsync())?.ToString()?.Trim().ToLowerInvariant();
        }
        if (kayitli is null) return Results.NotFound(new { hata = "Kanıt bulunamadı." });

        string sonuc = string.Equals(kayitli, girilen, StringComparison.OrdinalIgnoreCase) ? "Eşleşti" : "Eşleşmedi";

        await using var ins = new SqlCommand(@"
            INSERT INTO ButunlukKontrol (KanitID, PersonelID, KontrolYontemi, HesaplananSHA256, KontrolSonucu)
            VALUES (@KanitID, @PersonelID, N'Manuel', @Hash, @Sonuc)", con);
        ins.Parameters.AddWithValue("@KanitID", dto.KanitID);
        ins.Parameters.AddWithValue("@PersonelID", dto.PersonelID);
        ins.Parameters.AddWithValue("@Hash", girilen);
        ins.Parameters.AddWithValue("@Sonuc", sonuc);
        await ins.ExecuteNonQueryAsync();

        return Results.Ok(new { sonuc, hesaplanan = girilen, kayitli, mesaj = $"Manuel kontrol tamamlandı: {sonuc}" });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

app.MapPost("/api/butunluk/otomatik", async (OtomatikKontrolDto dto) =>
{
    try
    {
        await using var con = new SqlConnection(ConnStr);
        await con.OpenAsync();

        string? kayitli = null;
        string? kayitliYol = null;
        await using (var getCmd = new SqlCommand("SELECT SHA256, DosyaYolu FROM Kanit WHERE KanitID = @Id", con))
        {
            getCmd.Parameters.AddWithValue("@Id", dto.KanitID);
            await using var r = await getCmd.ExecuteReaderAsync();
            if (await r.ReadAsync())
            {
                kayitli = r.GetString(0).Trim().ToLowerInvariant();
                kayitliYol = r.GetString(1);
            }
        }
        if (kayitli is null) return Results.NotFound(new { hata = "Kanıt bulunamadı." });

        string hedefYol = string.IsNullOrWhiteSpace(dto.DosyaYolu) ? (kayitliYol ?? "") : dto.DosyaYolu.Trim();
        string? hesaplanan = null;
        string sonuc;

        if (!File.Exists(hedefYol))
        {
            sonuc = "Dosya Bulunamadı";
        }
        else
        {
            await using var fs = File.OpenRead(hedefYol);
            var hashBytes = await SHA256.HashDataAsync(fs);
            hesaplanan = Convert.ToHexString(hashBytes).ToLowerInvariant();
            sonuc = string.Equals(kayitli, hesaplanan, StringComparison.OrdinalIgnoreCase) ? "Eşleşti" : "Eşleşmedi";
        }

        await using var ins = new SqlCommand(@"
            INSERT INTO ButunlukKontrol (KanitID, PersonelID, KontrolYontemi, HesaplananSHA256, KontrolSonucu)
            VALUES (@KanitID, @PersonelID, N'Otomatik', @Hash, @Sonuc)", con);
        ins.Parameters.AddWithValue("@KanitID", dto.KanitID);
        ins.Parameters.AddWithValue("@PersonelID", dto.PersonelID);
        ins.Parameters.AddWithValue("@Hash", (object?)hesaplanan ?? DBNull.Value);
        ins.Parameters.AddWithValue("@Sonuc", sonuc);
        await ins.ExecuteNonQueryAsync();

        return Results.Ok(new { sonuc, hesaplanan, kayitli, dosyaYolu = hedefYol, mesaj = $"Otomatik kontrol tamamlandı: {sonuc}" });
    }
    catch (SqlException ex) { return Results.BadRequest(new { hata = ex.Message }); }
});

app.Run("http://localhost:5000");

record OlayCreateDto(string OlayAdi, string? OlayAciklamasi, DateTime OlayTarihi, string? OlayDurumu);
record DurumDto(string Durum);
record KanitCreateDto(int OlayID, int KanitTuruID, string KanitAdi, string? DosyaAdi, string DosyaYolu, long DosyaBoyutu, string? SHA256, string? KanitDurumu);
record PersonelCreateDto(int GorevID, string Ad, string Soyad, string Eposta, string? Telefon);
record TeslimCreateDto(int KanitID, int TeslimEdenID, int TeslimAlanID, string? TeslimAciklamasi);
record IncelemeCreateDto(int KanitID, int PersonelID, string IncelemeYontemi, string IncelemeSonucu, string? Aciklama);
record ManuelKontrolDto(int KanitID, int PersonelID, string GirilenSHA256);
record OtomatikKontrolDto(int KanitID, int PersonelID, string? DosyaYolu);
