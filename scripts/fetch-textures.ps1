# Descarga de Poly Haven (CC0) las texturas del modo realista y las reduce a 512 px.
# Uso: fetch-textures.ps1 -Sheet  -> lámina de candidatas en %TEMP%;  sin -Sheet -> assets/textures
param([switch]$Sheet, [string[]]$Candidates)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
$agent = 'ecci-rpg-local'
$cache = Join-Path $env:TEMP 'ecci-texturas'
New-Item -ItemType Directory -Force $cache | Out-Null

# Capa del juego = textura de Poly Haven
$layers = [ordered]@{
  plaster = 'painted_plaster_wall'; wood = 'fine_grained_wood'; metal = 'blue_metal_plate'; fabric = 'denim_fabric'; leaves = 'forest_leaves_02'
  concrete = 'concrete_floor_02'; asphalt = 'asphalt_02'; grass = 'leafy_grass'; hall = 'brown_floor_tiles'; bathroom = 'floor_tiles_02'
  parquet = 'oak_wood_planks'; ballast = 'gravel_stones'; classroom = 'granite_tile'; lab = 'granite_tile_03'; plaza = 'brick_pavement_03'; sidewalk = 'concrete_tiles_02'
}

function Get-Map([string]$id, [string]$kind) {
  $file = Join-Path $cache "$id-$kind.jpg"
  if (Test-Path $file) { return $file }
  $files = Invoke-RestMethod "https://api.polyhaven.com/files/$id" -UserAgent $agent
  $entry = if ($kind -eq 'diff') { $files.Diffuse } else { $files.nor_gl }
  $source = $entry.'1k'.jpg
  Invoke-WebRequest $source.url -OutFile $file -UserAgent $agent -UseBasicParsing
  if ((Get-FileHash $file -Algorithm MD5).Hash -ne $source.md5) { Remove-Item $file; throw "$id-${kind}: descarga incompleta" }
  $file
}

function New-Resized([string]$file, [int]$size) {
  $image = [Drawing.Image]::FromFile($file)
  $result = New-Object Drawing.Bitmap $size, $size
  $canvas = [Drawing.Graphics]::FromImage($result)
  $canvas.InterpolationMode = 'HighQualityBicubic'
  $canvas.PixelOffsetMode = 'HighQuality'
  # Sin esto los bordes se mezclan con transparente y se nota la junta al repetir.
  $wrap = New-Object Drawing.Imaging.ImageAttributes
  $wrap.SetWrapMode('Tile')
  $canvas.DrawImage($image, (New-Object Drawing.Rectangle 0, 0, $size, $size), 0, 0, $image.Width, $image.Height, 'Pixel', $wrap)
  $canvas.Dispose(); $image.Dispose()
  $result
}

if ($Sheet) {
  $cell = 190; $columns = 7
  $rows = [math]::Ceiling($Candidates.Count / $columns)
  $board = New-Object Drawing.Bitmap ($columns * $cell), ($rows * ($cell + 18))
  $canvas = [Drawing.Graphics]::FromImage($board)
  $font = New-Object Drawing.Font 'Consolas', 9
  for ($i = 0; $i -lt $Candidates.Count; $i++) {
    $x = ($i % $columns) * $cell; $y = [math]::Floor($i / $columns) * ($cell + 18)
    try {
      $tile = New-Resized (Get-Map $Candidates[$i] 'diff') ($cell - 4)
      $canvas.DrawImage($tile, $x, $y); $tile.Dispose()
    } catch { "$($Candidates[$i]): $($_.Exception.Message)" }
    $canvas.DrawString($Candidates[$i], $font, [Drawing.Brushes]::White, $x, $y + $cell - 3)
  }
  $board.Save((Join-Path $cache 'lamina.png')); $canvas.Dispose(); $board.Dispose()
  Join-Path $cache 'lamina.png'
  return
}

$target = Join-Path $PSScriptRoot '..\assets\textures'
New-Item -ItemType Directory -Force $target | Out-Null
$encoder = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 88L
foreach ($layer in $layers.Keys) {
  foreach ($kind in 'diff', 'nor') {
    $bitmap = New-Resized (Get-Map $layers[$layer] $kind) 512
    $bitmap.Save((Join-Path (Resolve-Path $target) "${layer}_$kind.jpg"), $encoder, $quality)
    $bitmap.Dispose()
  }
}
"$($layers.Count) capas, $([math]::Round((Get-ChildItem $target | Measure-Object Length -Sum).Sum / 1MB, 1)) MB"
