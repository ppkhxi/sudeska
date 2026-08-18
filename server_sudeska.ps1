# =====================================================================
#  SUDESKA - server lokal
#  Tidak perlu Python / instalasi apa pun. Cukup PowerShell bawaan Windows.
#  Dijalankan lewat "JALANKAN SUDESKA.bat".
#
#  Selain menyajikan halaman, server ini juga menyimpan data project dan
#  menerima hasil ukur dari form petugas. Koordinat rencana TIDAK PERNAH
#  dikirim ke perangkat petugas - perhitungan validasi dikerjakan di sini,
#  yang dikembalikan hanya putusan Valid / Cek Validasi beserta jaraknya.
# =====================================================================

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Definition

# --- Folder penyimpanan data ---
$dirData    = Join-Path $root 'data'
$dirProject = Join-Path $dirData 'project'
$dirHasil   = Join-Path $dirData 'hasil'
foreach ($d in @($dirData, $dirProject, $dirHasil)) {
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d | Out-Null }
}

# --- Cari port yang bebas, mulai dari 8766 ---
$port = 0
foreach ($p in 8766..8790) {
    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://localhost:$p/")
    try {
        $listener.Start()
        $port = $p
        break
    } catch {
        try { $listener.Close() } catch {}
        $listener = $null
    }
}

if ($port -eq 0) {
    Write-Host ""
    Write-Host "GAGAL: tidak ada port bebas di rentang 8766-8790." -ForegroundColor Red
    Write-Host "Tutup aplikasi lain yang memakai port tersebut, lalu coba lagi."
    Read-Host "Tekan Enter untuk menutup"
    exit 1
}

$url = "http://localhost:$port/sudeska.html"

Write-Host ""
Write-Host "  SUDESKA berjalan di: $url" -ForegroundColor Green
Write-Host "  Folder             : $root"
Write-Host "  Data tersimpan di  : $dirData"
Write-Host ""
Write-Host "  Jendela ini harus tetap terbuka selama aplikasi dipakai."
Write-Host "  Untuk berhenti: tekan Ctrl+C atau tutup jendela ini."
Write-Host ""

Start-Process $url

# --- Tipe MIME ---
$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.htm'  = 'text/html; charset=utf-8'
    '.js'   = 'application/javascript; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.geojson' = 'application/json; charset=utf-8'
    '.csv'  = 'text/csv; charset=utf-8'
    '.txt'  = 'text/plain; charset=utf-8'
    '.xlsx' = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    '.docx' = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.svg'  = 'image/svg+xml'
    '.ico'  = 'image/x-icon'
}

# =====================================================================
#  Fungsi bantu
# =====================================================================

# Nama berkas hanya boleh huruf, angka, dan garis bawah - menahan upaya
# menjangkau folder di luar tempat penyimpanan.
function Get-Slug([string]$teks) {
    if ([string]::IsNullOrWhiteSpace($teks)) { return '' }
    $s = ($teks -replace '[^A-Za-z0-9_-]', '_').Trim('_')
    if ($s.Length -gt 80) { $s = $s.Substring(0, 80) }
    return $s.ToLower()
}

function Get-Angka($nilai) {
    if ($null -eq $nilai) { return [double]::NaN }
    $teks = ([string]$nilai).Trim().Replace(',', '.')
    if ($teks -eq '') { return [double]::NaN }
    $keluar = 0.0
    if ([double]::TryParse($teks, [System.Globalization.NumberStyles]::Float,
                           [System.Globalization.CultureInfo]::InvariantCulture, [ref]$keluar)) {
        return $keluar
    }
    return [double]::NaN
}

# Konversi lat/lon WGS84 ke UTM. Rumus sama persis dengan yang dipakai
# XLSForm dan halaman Proses, supaya angkanya tidak berbeda.
function Convert-LatLonKeUTM([double]$lat, [double]$lon, [double]$zona) {
    $e2  = 0.0066943799901413165
    $ep2 = $e2 / (1 - $e2)
    $a   = 6378137.0
    $k0  = 0.9996

    $p  = $lat * [Math]::PI / 180
    $l  = $lon * [Math]::PI / 180
    $l0 = (($zona * 6) - 183) * [Math]::PI / 180

    $N = $a / [Math]::Sqrt(1 - $e2 * [Math]::Sin($p) * [Math]::Sin($p))
    $T = [Math]::Tan($p) * [Math]::Tan($p)
    $C = $ep2 * [Math]::Cos($p) * [Math]::Cos($p)
    $A = [Math]::Cos($p) * ($l - $l0)
    $M = $a * ((1 - $e2/4 - 3*$e2*$e2/64 - 5*$e2*$e2*$e2/256) * $p `
        - (3*$e2/8 + 3*$e2*$e2/32 + 45*$e2*$e2*$e2/1024) * [Math]::Sin(2*$p) `
        + (15*$e2*$e2/256 + 45*$e2*$e2*$e2/1024) * [Math]::Sin(4*$p) `
        - (35*$e2*$e2*$e2/3072) * [Math]::Sin(6*$p))

    $x = $k0 * $N * ($A + (1 - $T + $C) * [Math]::Pow($A,3) / 6 `
       + (5 - 18*$T + $T*$T + 72*$C - 58*$ep2) * [Math]::Pow($A,5) / 120) + 500000
    $y = $k0 * ($M + $N * [Math]::Tan($p) * ($A*$A/2 `
       + (5 - $T + 9*$C + 4*$C*$C) * [Math]::Pow($A,4) / 24 `
       + (61 - 58*$T + $T*$T + 600*$C - 330*$ep2) * [Math]::Pow($A,6) / 720))
    if ($lat -lt 0) { $y = $y + 10000000 }

    return @{ x = $x; y = $y }
}

function Read-BodyJson($request) {
    $reader = New-Object System.IO.StreamReader($request.InputStream, $request.ContentEncoding)
    $teks = $reader.ReadToEnd()
    $reader.Close()
    if ([string]::IsNullOrWhiteSpace($teks)) { return $null }
    return ($teks | ConvertFrom-Json)
}

function Get-ProjectPath([string]$slug) { return (Join-Path $dirProject ($slug + '.json')) }
function Get-HasilPath([string]$slug)   { return (Join-Path $dirHasil ($slug + '.json')) }

function Read-JsonFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
    $isi = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
    if ([string]::IsNullOrWhiteSpace($isi)) { return $null }
    return ($isi | ConvertFrom-Json)
}

function Write-JsonFile([string]$path, $obj) {
    $teks = $obj | ConvertTo-Json -Depth 12
    [System.IO.File]::WriteAllText($path, $teks, (New-Object System.Text.UTF8Encoding($false)))
}

# =====================================================================
#  Penanganan API
# =====================================================================

function Invoke-Api($request) {
    try {
        $p = Read-BodyJson $request
        if ($null -eq $p) { return @{ ok = $false; pesan = 'Isi kiriman kosong.' } }

        $aksi = if ($null -ne $p.'aksi') { [string]$p.'aksi' } else { '' }
        switch ($aksi) {
            'list_project'    { return Aksi-ListProject }
            'daftar_project'  { return Aksi-DaftarProject $p }
            'ambil_project'   { return Aksi-AmbilProject $p }
            'kirim_hasil'     { return Aksi-KirimHasil $p }
            'ambil_hasil'     { return Aksi-AmbilHasil $p }
            default           { return @{ ok = $false; pesan = 'Aksi tidak dikenal: ' + $aksi } }
        }
    } catch {
        return @{ ok = $false; pesan = 'Kesalahan server: ' + $_.Exception.Message }
    }
}

function Aksi-ListProject() {
    $projects = @()
    $projDir = Get-ProjectDir
    if (Test-Path $projDir) {
        Get-ChildItem -Path $projDir -Filter "*.json" | ForEach-Object {
            $proj = Read-JsonFile $_.FullName
            if ($null -ne $proj) {
                $projects += @{
                    slug  = $proj.slug
                    judul = $proj.meta.judul
                }
            }
        }
    }
    return @{ ok = $true; projects = $projects }
}

function Aksi-DaftarProject($p) {
    if ($null -eq $p.titik -or $p.titik.Count -eq 0) { return @{ ok = $false; pesan = 'Project tanpa titik rencana.' } }

    $slug = Get-Slug ([string]$p.slug)
    if ($slug -eq '') { return @{ ok = $false; pesan = 'Slug project tidak sah.' } }

    $tolM = [double](Get-Angka $p.tolM)
    $zona = [double](Get-Angka $p.zona)

    $simpan = [ordered]@{
        slug        = $slug
        meta        = $p.meta
        tolM        = if ([double]::IsNaN($tolM)) { $null } else { $tolM }
        zona        = if ([double]::IsNaN($zona)) { $null } else { $zona }
        titik       = $p.titik
        didaftarkan = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    }
    Write-JsonFile (Get-ProjectPath $slug) $simpan
    return @{ ok = $true; slug = $slug; jumlahTitik = @($p.titik).Count }
}

function Aksi-AmbilProject($p) {
    $slug = Get-Slug ([string]$p.p)
    $pr = Read-JsonFile (Get-ProjectPath $slug)
    if ($null -eq $pr) { return @{ ok = $false; pesan = 'Project tidak ditemukan.' } }

    if (([string]$p.mode) -eq 'operator') {
        return @{ ok = $true; project = $pr }
    }

    # Versi petugas. Koordinat rencana ikut disertakan karena dipakai
    # sebagai pembanding peringatan di perangkat petugas - supaya
    # peringatan tetap muncul walau tanpa sinyal. Yang dijaga adalah
    # tampilannya: form petugas tidak pernah memunculkan angka ini.
    return @{
        ok = $true
        project = [ordered]@{
            slug     = $pr.slug
            nama     = $pr.meta.sudeska_project
            pemegang = $pr.meta.naskah_nama_pemegang
            tolM     = $pr.tolM
            zona     = $pr.zona
            titik    = $pr.titik
        }
    }
}

function Aksi-KirimHasil($p) {
    $slug = Get-Slug ([string]$p.slug)
    $pr = Read-JsonFile (Get-ProjectPath $slug)
    if ($null -eq $pr) { return @{ ok = $false; pesan = 'Project tidak ditemukan.' } }

    $regu = ([string]$p.regu).Trim()
    if ($regu -eq '') { $regu = 'Tanpa nama' }

    $rencana = @{}
    foreach ($t in @($pr.titik)) { $rencana[[string]$t.no_urut] = $t }

    $tol = [double]$pr.tolM
    $lama = @(Read-JsonFile (Get-HasilPath $slug)) | Where-Object { $_ -ne $null -and $_.no_urut }
    $baru = @()
    $putusan = @()

    foreach ($isian in @($p.isian)) {
        $no = [string]$isian.no_urut
        if (-not $rencana.ContainsKey($no)) { continue }
        $t = $rencana[$no]

        $metodeKoordinat = [string]$isian.metode
        if ($metodeKoordinat -eq '') { $metodeKoordinat = 'manual_utm' }

        $xu = [double]::NaN
        $yu = [double]::NaN
        if ($metodeKoordinat -eq 'gps_otomatis') {
            $lat = Get-Angka $isian.lat
            $lon = Get-Angka $isian.lon
            if (-not [double]::IsNaN($lat) -and -not [double]::IsNaN($lon)) {
                $u = Convert-LatLonKeUTM $lat $lon ([double]$pr.zona)
                $xu = $u.x
                $yu = $u.y
            }
        } else {
            $xu = Get-Angka $isian.x
            $yu = Get-Angka $isian.y
        }

        if ([double]::IsNaN($xu) -or [double]::IsNaN($yu)) { continue }

        $xi = Get-Angka $t.x
        $yi = Get-Angka $t.y
        if ([double]::IsNaN($xi) -or [double]::IsNaN($yi)) { continue }

        $dx = $xu - $xi
        $dy = $yu - $yi
        $jarak = [Math]::Sqrt($dx*$dx + $dy*$dy)
        $status = if ($jarak -le $tol) { 'Valid' } else { 'Cek Validasi' }

        $baru += [ordered]@{
            no_urut   = $no
            pal       = $t.pal
            regu      = $regu
            metode    = $metodeKoordinat
            x         = [Math]::Round($xu, 3)
            y         = [Math]::Round($yu, 3)
            lat       = $isian.lat
            lon       = $isian.lon
            akurasi   = $isian.akurasi
            jarak     = [Math]::Round($jarak, 3)
            status    = $status
            catatan   = [string]$isian.catatan
            pelaksana = [string]$isian.pelaksana
            tanggal   = [string]$isian.tanggal
            dikirim   = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        }

        $putusan += [ordered]@{
            no_urut = $no
            status  = $status
            jarak   = [Math]::Round($jarak, 3)
            tol     = $tol
        }
    }

    $nomorBaru = @($baru | ForEach-Object { [string]$_.no_urut })
    $gabungan = @($lama | Where-Object { $nomorBaru -notcontains [string]$_.no_urut }) + $baru
    $gabungan = @($gabungan | Sort-Object { [double](Get-Angka $_.no_urut) })

    Write-JsonFile (Get-HasilPath $slug) $gabungan
    return @{ ok = $true; diterima = $putusan.Count; putusan = $putusan }
}

function Aksi-AmbilHasil($p) {
    $slug = Get-Slug ([string]$p.p)
    $pr = Read-JsonFile (Get-ProjectPath $slug)
    if ($null -eq $pr) { return @{ ok = $false; pesan = 'Project tidak ditemukan.' } }

    $daftar = @(Read-JsonFile (Get-HasilPath $slug)) | Where-Object { $_ -ne $null -and $_.no_urut }
    return @{
        ok = $true
        jumlahTitik = @($pr.titik).Count
        hasil = @($daftar)
    }
}

# =====================================================================
#  Perulangan utama
# =====================================================================

try {
    while ($listener.IsListening) {
        $context  = $listener.GetContext()
        $request  = $context.Request
        $response = $context.Response

        try {
            $rel = [System.Uri]::UnescapeDataString($request.Url.AbsolutePath).TrimStart('/')

            # ---------- Jalur API ----------
            if ($rel -eq 'api' -or $rel -eq 'api/') {
                $hasilApi = $null
                try {
                    $hasilApi = Invoke-Api $request
                } catch {
                    $hasilApi = @{ ok = $false; pesan = $_.Exception.Message }
                    Write-Host "  ! api: $($_.Exception.Message)" -ForegroundColor Yellow
                }

                $json = $hasilApi | ConvertTo-Json -Depth 12
                $body = [System.Text.Encoding]::UTF8.GetBytes($json)
                $response.ContentType = 'application/json; charset=utf-8'
                $response.StatusCode = 200
                $response.ContentLength64 = $body.Length
                $response.OutputStream.Write($body, 0, $body.Length)
                $response.OutputStream.Close()
                continue
            }

            # ---------- Berkas biasa ----------
            if ([string]::IsNullOrWhiteSpace($rel)) { $rel = 'sudeska.html' }
            $rel = $rel -replace '/', '\'

            $path = Join-Path $root $rel
            $full = [System.IO.Path]::GetFullPath($path)

            # Jangan izinkan akses ke luar folder aplikasi
            if (-not $full.StartsWith([System.IO.Path]::GetFullPath($root), [System.StringComparison]::OrdinalIgnoreCase)) {
                $response.StatusCode = 403
                $body = [System.Text.Encoding]::UTF8.GetBytes('403 - akses ditolak')
            }
            elseif (Test-Path -LiteralPath $full -PathType Leaf) {
                $ext = [System.IO.Path]::GetExtension($full).ToLower()
                $type = $mime[$ext]
                if (-not $type) { $type = 'application/octet-stream' }
                $response.ContentType = $type
                $response.StatusCode = 200
                $body = [System.IO.File]::ReadAllBytes($full)
            }
            else {
                $response.StatusCode = 404
                $response.ContentType = 'text/plain; charset=utf-8'
                $body = [System.Text.Encoding]::UTF8.GetBytes("404 - tidak ditemukan: $rel")
            }

            $response.ContentLength64 = $body.Length
            $response.OutputStream.Write($body, 0, $body.Length)
        }
        catch {
            Write-Host "  ! kesalahan: $($_.Exception.Message)" -ForegroundColor Yellow
        }
        finally {
            try { $response.OutputStream.Close() } catch {}
        }
    }
}
finally {
    try { $listener.Stop(); $listener.Close() } catch {}
    Write-Host ""
    Write-Host "  Server SUDESKA dihentikan."
}
