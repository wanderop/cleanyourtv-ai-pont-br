# Gera wallpapers 1280x720 a partir do TMDB e monta uma pasta de tema
# do launcher CleanYourTV. O tema e aplicado depois com tools\theme.ps1.
#
# Como funciona: le a chave da API do TMDB (nao guarda a chave aqui), busca os
# filmes em alta da semana no TMDB, baixa capa de fundo e poster, monta uma imagem HTML para cada
# filme e usa o Chrome/Edge em modo headless para "fotografar" cada uma em 1280x720. O launcher
# nao tem WebView nem Internet: ele so exibe as imagens estaticas e troca de uma para outra no
# intervalo configurado em config.json (wallpaper_rotation_minutes).
#
# Uso (na raiz do repositorio):
#   $env:TMDB_API_KEY = '<chave>'
#   powershell -NoProfile -ExecutionPolicy Bypass -File ai-pont-br\gerar-wallpapers-filmes.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File ai-pont-br\gerar-wallpapers-filmes.ps1 -Count 10
#
# A chave do TMDB nao fica no repositorio. Passe por -TmdbKey, pela variavel de ambiente
# TMDB_API_KEY ou por -PhpSource apontando para um arquivo local que tenha api_key = '...'.
#
# Parametros opcionais:
#   -TmdbKey    chave da API do TMDB (padrao: $env:TMDB_API_KEY)
#   -PhpSource  arquivo local com a chave no formato api_key = '...' (opcional)
#   -ThemeDir   pasta do tema de saida (padrao: ai-pont-br\tema-filmes)
#   -Count      quantos filmes virar wallpaper (1 a 10; padrao 10)
#   -Chrome     caminho do chrome.exe/msedge.exe (padrao: procura nos locais comuns)
param(
    [string]$TmdbKey = $env:TMDB_API_KEY,
    [string]$PhpSource = '',
    [string]$ThemeDir = (Join-Path $PSScriptRoot 'tema-filmes'),
    [int]$Count = 10,
    [string]$Chrome = ''
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Web
Add-Type -AssemblyName System.Drawing

$apiKey = $TmdbKey
if (-not $apiKey -and $PhpSource) {
    if (-not (Test-Path -LiteralPath $PhpSource)) { throw "Arquivo nao encontrado: $PhpSource" }
    $php = Get-Content -Raw -LiteralPath $PhpSource
    $keyMatch = [regex]::Match($php, "api_key\s*=\s*'([^']+)'")
    if (-not $keyMatch.Success) { throw 'Nao encontrei a chave api_key no arquivo informado.' }
    $apiKey = $keyMatch.Groups[1].Value
}
if (-not $apiKey) { throw 'Informe a chave do TMDB em -TmdbKey, na variavel TMDB_API_KEY ou em -PhpSource <arquivo>. A chave nao fica no repositorio.' }

if (-not $Chrome) {
    foreach ($candidate in @(
        'C:\Program Files\Google\Chrome\Application\chrome.exe',
        'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
        'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
        'C:\Program Files\Microsoft\Edge\Application\msedge.exe'
    )) {
        if (Test-Path -LiteralPath $candidate) { $Chrome = $candidate; break }
    }
}
if (-not $Chrome -or -not (Test-Path -LiteralPath $Chrome)) { throw 'Chrome ou Edge nao encontrado. Passe -Chrome <caminho do executavel>.' }

if ($Count -lt 1) { $Count = 1 }
if ($Count -gt 10) { $Count = 10 }

$trending = Invoke-RestMethod -Uri "https://api.themoviedb.org/3/trending/movie/week?api_key=$apiKey&language=pt-BR" -TimeoutSec 30
$movies = @($trending.results | Select-Object -First $Count)
if ($movies.Count -eq 0) { throw 'O TMDB nao retornou filmes.' }

$genres = @{}
try {
    $genreData = Invoke-RestMethod -Uri "https://api.themoviedb.org/3/genre/movie/list?api_key=$apiKey&language=pt-BR" -TimeoutSec 30
    foreach ($g in @($genreData.genres)) { $genres[[int]$g.id] = [string]$g.name }
} catch {
    Write-Host 'Aviso: nao consegui buscar os generos; os wallpapers ficarao so com nota.'
}

function Resumo {
    param([string]$texto, [int]$limite = 240)
    if (-not $texto) { return '' }
    $t = ($texto -replace '<[^>]+>', '') -replace '\s+', ' '
    $t = $t.Trim()
    if ($t.Length -le $limite) { return $t }
    $corte = $t.Substring(0, $limite)
    $espaco = $corte.LastIndexOf(' ')
    if ($espaco -gt 0) { $corte = $corte.Substring(0, $espaco) }
    return $corte + '...'
}

function Get-CacheFile {
    param([string]$url, [string]$dest)
    if (-not (Test-Path -LiteralPath $dest) -or (Get-Item -LiteralPath $dest).Length -eq 0) {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 90
    }
    return $dest
}

$cache = Join-Path $env:LOCALAPPDATA 'Temp\opencode\tmdb-filmes-cache'
$profileDir = Join-Path $cache 'chrome-profile'
$wallDir = Join-Path $ThemeDir 'wallpapers'
New-Item -ItemType Directory -Force -Path $cache, $profileDir, $wallDir | Out-Null

# Remove apenas wallpapers antigos da pasta do tema (o tema so le imagens de wallpapers/).
Get-ChildItem -LiteralPath $wallDir -File | Where-Object { $_.Extension -match '^\.(jpe?g|png|webp)$' } | Remove-Item -Force

$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
$utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false

$index = 0
$manifest = @()
foreach ($mv in $movies) {
    $index++
    $title = [string]$mv.title
    $overview = [string]$mv.overview
    $nota = ([double]$mv.vote_average).ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture)
    $bgPath = [string]$mv.backdrop_path
    $posterPath = [string]$mv.poster_path

    $genreNames = @()
    foreach ($gid in @($mv.genre_ids)) {
        if ($genres.ContainsKey([int]$gid)) { $genreNames += $genres[[int]$gid] }
    }
    $genreText = (@($genreNames | Select-Object -First 3)) -join ', '

    $bgB64 = $null
    if ($bgPath) {
        $bgName = Split-Path -Leaf $bgPath
        $bgFile = Get-CacheFile -url "https://image.tmdb.org/t/p/w1280$bgPath" -dest (Join-Path $cache ("bg-" + $bgName))
        $bgB64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($bgFile))
    }
    $posterB64 = $null
    if ($posterPath) {
        $posterName = Split-Path -Leaf $posterPath
        $posterFile = Get-CacheFile -url "https://image.tmdb.org/t/p/w500$posterPath" -dest (Join-Path $cache ("poster-" + $posterName))
        $posterB64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($posterFile))
    }

    $bgStyle = if ($bgB64) { "background-image:url('data:image/jpeg;base64,$bgB64')" } else { 'background:linear-gradient(135deg,#1c2433,#05060a)' }
    $posterHtml = if ($posterB64) { "<div class=""poster""><img src=""data:image/jpeg;base64,$posterB64"" alt=""""></div>" } else { '' }

    $titleEnc = [System.Web.HttpUtility]::HtmlEncode($title)
    $genreEnc = [System.Web.HttpUtility]::HtmlEncode($genreText)
    $overviewEnc = [System.Web.HttpUtility]::HtmlEncode((Resumo -texto $overview -limite 240))
    $metaHtml = if ($genreText) { "<span class=""rating"">&#11088; $nota</span> &nbsp;&bull;&nbsp; $genreEnc" } else { "<span class=""rating"">&#11088; $nota</span>" }

    $html = @"
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<title>$titleEnc</title>
<style>
html, body { margin: 0; padding: 0; width: 1280px; height: 720px; overflow: hidden; background: #000; font-family: Arial, Helvetica, sans-serif; }
.movie { position: relative; width: 1280px; height: 720px; background-size: cover; background-position: center; background-repeat: no-repeat; }
.shade { position: absolute; left: 0; top: 0; right: 0; bottom: 0;
  background:
    linear-gradient(180deg, rgba(0,0,0,.86) 0%, rgba(0,0,0,.42) 13%, rgba(0,0,0,.05) 30%, rgba(0,0,0,.10) 62%, rgba(0,0,0,.55) 84%, rgba(0,0,0,.92) 100%),
    linear-gradient(90deg, rgba(0,0,0,.88) 0%, rgba(0,0,0,.70) 28%, rgba(0,0,0,.25) 52%, rgba(0,0,0,.12) 100%);
}
.overlay { position: absolute; left: 0; top: 0; right: 0; bottom: 0; padding: 146px 64px 0 72px; box-sizing: border-box; display: flex; justify-content: space-between; align-items: flex-start; }
.content { width: 650px; color: #fff; }
h1 { font-size: 42px; line-height: 1.12; margin: 0 0 12px 0; font-weight: 700; letter-spacing: -.3px; text-shadow: 0 2px 16px rgba(0,0,0,.8); }
.meta { font-size: 21px; color: #d0d0d0; margin-bottom: 14px; white-space: nowrap; text-shadow: 0 1px 8px rgba(0,0,0,.85); }
.meta .rating { color: #FFD700; font-weight: 700; }
p { font-size: 20px; line-height: 1.5; color: #e6e6e6; margin: 0; display: -webkit-box; -webkit-line-clamp: 4; -webkit-box-orient: vertical; overflow: hidden; text-shadow: 0 1px 8px rgba(0,0,0,.9); }
.poster { flex: 0 0 auto; margin-top: 10px; }
.poster img { height: 292px; border-radius: 12px; display: block; box-shadow: 0 12px 44px rgba(0,0,0,.7); }
</style>
</head>
<body>
<div class="movie" style="$bgStyle">
<div class="shade"></div>
<div class="overlay">
  <div class="content">
    <h1>$titleEnc</h1>
    <div class="meta">$metaHtml</div>
    <p>$overviewEnc</p>
  </div>
  $posterHtml
</div>
</div>
</body>
</html>
"@

    $htmlFile = Join-Path $cache ("filme-$index.html")
    [System.IO.File]::WriteAllText($htmlFile, $html, $utf8NoBom)
    $pngFile = Join-Path $cache ("filme-$index.png")
    if (Test-Path -LiteralPath $pngFile) { Remove-Item -LiteralPath $pngFile -Force }
    $uri = ([System.Uri]$htmlFile).AbsoluteUri
    $chromeArgs = @(
        '--headless=new',
        '--disable-gpu',
        '--hide-scrollbars',
        '--force-device-scale-factor=1',
        '--window-size=1280,720',
        "--user-data-dir=$profileDir",
        '--no-first-run',
        '--disable-extensions',
        '--virtual-time-budget=2500',
        "--screenshot=$pngFile",
        $uri
    )
    $proc = Start-Process -FilePath $Chrome -ArgumentList $chromeArgs -PassThru -Wait -WindowStyle Hidden
    if (-not (Test-Path -LiteralPath $pngFile)) { throw "Chrome nao gerou o screenshot do filme $index ($title)." }

    $jpgOut = Join-Path $wallDir ('filme-{0:D2}.jpg' -f $index)
    $img = [System.Drawing.Image]::FromFile($pngFile)
    try {
        $bmp = New-Object -TypeName System.Drawing.Bitmap -ArgumentList 1280, 720
        $gfx = [System.Drawing.Graphics]::FromImage($bmp)
        $gfx.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $gfx.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $gfx.DrawImage($img, (New-Object -TypeName System.Drawing.Rectangle -ArgumentList 0, 0, 1280, 720))
        $gfx.Dispose()
        $chosenQuality = 0
        foreach ($q in 86, 82, 78, 74, 70, 64, 58) {
            $encParams = New-Object -TypeName System.Drawing.Imaging.EncoderParameters -ArgumentList 1
            $encParams.Param[0] = New-Object -TypeName System.Drawing.Imaging.EncoderParameter -ArgumentList ([System.Drawing.Imaging.Encoder]::Quality), ([long]$q)
            $bmp.Save($jpgOut, $jpegCodec, $encParams)
            $encParams.Dispose()
            $chosenQuality = $q
            if ((Get-Item -LiteralPath $jpgOut).Length -le 290KB) { break }
        }
        $bmp.Dispose()
    } finally {
        $img.Dispose()
    }

    $sizeKb = [math]::Round((Get-Item -LiteralPath $jpgOut).Length / 1KB, 1)
    $manifest += [pscustomobject]@{ File = [System.IO.Path]::GetFileName($jpgOut); Title = $title; Quality = $chosenQuality; KB = $sizeKb }
    Write-Host ("{0}  {1}  ({2} KB, q={3})" -f [System.IO.Path]::GetFileName($jpgOut), $title, $sizeKb, $chosenQuality)
}

$config = [ordered]@{
    dock_apps                 = @(
        'br.com.saimo.tv',
        'com.integration.unitvsiptv',
        'io.gh.reisxd.tizentube.fortaleza',
        'com.android.vending',
        'com.esaba.downloader',
        'com.alphainventor.filemanager'
    )
    fill_dock                 = $true
    hidden_apps               = @(
        'com.mediatek.wwtv.tvcenter',
        'com.android.tv.settings',
        'com.cltv.fast',
        'com.mitv.gallery'
    )
    live_tv_package           = 'com.mediatek.wwtv.tvcenter'
    columns                   = 6
    rows_below_dock           = 0
    dock_title                = $false
    dock_band                 = $false
    ambient_glow              = $false
    app_glow                  = $false
    background_color          = '#000000'
    wallpaper                 = $true
    wallpaper_rotation_minutes = 1
    wallpaper_order           = 'sequential'
    wallpaper_dim             = 0
    wallpaper_captions        = $false
}
$json = $config | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText((Join-Path $ThemeDir 'config.json'), $json, $utf8NoBom)

Write-Host ''
Write-Host "Tema gerado em: $ThemeDir"
Write-Host ("Wallpapers: {0} imagens; rotacao: 1 minuto; ordem sequencial; dock_title=false; dock_band=false; ambient_glow=false; app_glow=false." -f $manifest.Count)
Write-Host 'Aplique na TV com:'
Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File tools\theme.ps1 -TvHost <ip-da-tv>:5555 `"$ThemeDir`""
