# ============================================================================
#  set-wallpaper.ps1  --  Ronda (Spain) desktop wallpaper
#
#  Downloads THIS specific picture from windows10spotlight.com, then crops it
#  so that a FIXED 10px margin from the picture's right edge is removed and
#  that exact point is pinned to the screen's right edge -- for ANY screen
#  resolution / aspect ratio (the image is scaled to fill by height, then
#  right-anchored and cropped from the left).
#
#  The picture (1920x1080) is never committed; it is downloaded on each run.
# ============================================================================

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# --- THIS one specific picture (Ronda) -------------------------------------
$Url     = 'https://windows10spotlight.com/wp-content/uploads/2017/04/3ed2b2b361c4d1916e9f3473ade19641.jpg'
$Referer = 'https://windows10spotlight.com/images/1889'

# The single fixed crop point: 10 px in from the ORIGINAL picture's right edge.
# (No other option -- this is the exact margin that was chosen.)
$RightMarginPx = 10.0

# --- where to store the images (stable folder; created if missing) ----------
# Works when run locally (-File) or straight from the web (irm | iex).
$dir = if ($PSScriptRoot)      { $PSScriptRoot }
       elseif ($env:RONDA_DIR) { $env:RONDA_DIR }
       else                    { Join-Path $env:LOCALAPPDATA 'ronda-wallpaper' }
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$src = Join-Path $dir 'ronda-source.jpg'
$out = Join-Path $dir 'ronda-wallpaper.jpg'

# --- download the picture (needs a browser UA + referer, else HTTP 403) -----
Write-Host 'Downloading Ronda picture...'
irm $Url -OutFile $src -Headers @{
    'User-Agent' = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
    'Referer'    = $Referer
}

# --- physical screen resolution (fall back to primary bounds) ---------------
$vc = Get-CimInstance Win32_VideoController |
      Where-Object { $_.CurrentHorizontalResolution -gt 0 } |
      Select-Object -First 1
if ($vc) {
    [double]$screenW = $vc.CurrentHorizontalResolution
    [double]$screenH = $vc.CurrentVerticalResolution
} else {
    Add-Type -AssemblyName System.Windows.Forms
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    [double]$screenW = $b.Width
    [double]$screenH = $b.Height
}

# --- crop math --------------------------------------------------------------
$img = [System.Drawing.Image]::FromFile($src)
[double]$iw = $img.Width
[double]$ih = $img.Height
[double]$anchorX = $iw - $RightMarginPx          # the point pinned to the right edge

# Scale to FILL the screen (cover), then take a screen-shaped window whose
# right edge sits exactly on $anchorX -> that point lands on the screen edge.
[double]$scale = [Math]::Max($screenW / $iw, $screenH / $ih)
[int]$cropW = [Math]::Round($screenW / $scale)
[int]$cropH = [Math]::Round($screenH / $scale)
[int]$srcX  = [Math]::Round($anchorX - $cropW)   # right-anchored
[int]$srcY  = [Math]::Round(($ih - $cropH) / 2)  # vertically centered
# keep the window inside the picture
if ($srcX -lt 0)              { $srcX = 0 }
if ($srcX -gt [int]$iw-$cropW){ $srcX = [int]$iw - $cropW }
if ($srcY -lt 0)              { $srcY = 0 }
if ($srcY -gt [int]$ih-$cropH){ $srcY = [int]$ih - $cropH }

# --- render at exact screen size --------------------------------------------
$bmp = New-Object System.Drawing.Bitmap([int]$screenW, [int]$screenH)
$g   = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$dest = New-Object System.Drawing.Rectangle(0, 0, [int]$screenW, [int]$screenH)
$g.DrawImage($img, $dest, $srcX, $srcY, $cropW, $cropH, [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose()

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() |
         Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 95L)
$bmp.Save($out, $codec, $ep)
$bmp.Dispose(); $img.Dispose()

# --- apply as Fill wallpaper ------------------------------------------------
Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name WallpaperStyle -Value '10'  # Fill
Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name TileWallpaper  -Value '0'
$sig = '[DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int SystemParametersInfo(int a, int b, string c, int d);'
$api = Add-Type -MemberDefinition $sig -Name Wp -Namespace Native -PassThru
[void]$api::SystemParametersInfo(20, 0, $out, 3)   # SPI_SETDESKWALLPAPER | UPDATEINIFILE | SENDCHANGE

Write-Host ("Screen {0}x{1}  ->  crop x={2} y={3} w={4} h={5}  ->  {6}" -f `
    [int]$screenW, [int]$screenH, $srcX, $srcY, $cropW, $cropH, $out)
