# 掃描影片，產生可用 Excel 編輯的壓縮清單（只讀取，不會更動影片）
# 用法：.\1-scan.ps1 "D:\影片"
param(
    [Parameter(Mandatory = $true)][string]$Folder,
    [string]$List = (Join-Path $PSScriptRoot '壓縮清單.csv'),
    [int]$MinSizeMB = 50,       # 小於這個大小的不推薦
    [int]$MinSavingPct = 30     # 預估省不到這個比例的不推薦
)
if (-not (Get-Command ffprobe -ErrorAction SilentlyContinue)) { throw '找不到 ffprobe，請先安裝 ffmpeg 並重開終端機。' }
if (-not (Test-Path -LiteralPath $Folder -PathType Container)) { throw "找不到資料夾：$Folder" }
if (Test-Path -LiteralPath $List) { throw "清單已存在，為避免蓋掉你的調整，請先改名、刪除，或用 -List 指定別的檔名：$List" }

$inv = [Globalization.CultureInfo]::InvariantCulture
$exts = '.mp4', '.mov', '.mkv', '.avi', '.m4v', '.wmv'
$files = @(Get-ChildItem -LiteralPath $Folder -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $exts -contains $_.Extension -and $_.Directory.Name -ne '壓縮後' })
$n = 0
$rows = foreach ($f in $files) {
    $n++
    Write-Progress -Activity '掃描影片' -Status "$n / $($files.Count)  $($f.Name)" -PercentComplete (100 * $n / $files.Count)
    $w = 0; $h = 0; $sec = 0.0; $codec = ''
    try {
        $j = (& ffprobe -v quiet -print_format json -show_format -show_streams $f.FullName) -join "`n" | ConvertFrom-Json
        $v = @($j.streams | Where-Object { $_.codec_type -eq 'video' -and $_.disposition.attached_pic -ne 1 })[0]
        if ($v) { $w = [int]$v.width; $h = [int]$v.height; $codec = $v.codec_name }
        if ($j.format.duration) { $sec = [double]::Parse($j.format.duration, $inv) }
    } catch { }

    $sizeMB = $f.Length / 1MB
    $pick = 'N'; $shrink = 'N'; $estMB = $null; $pct = $null; $mbps = $null
    if ($w -eq 0 -or $h -eq 0 -or $sec -le 0) {
        $why = '讀不到影片資訊'
    } else {
        $mbps = $f.Length * 8 / $sec / 1e6
        $long = [math]::Max($w, $h); $short = [math]::Min($w, $h)
        $r = 1.0
        if ($long -gt 1280 -or $short -gt 720) { $shrink = 'Y'; $r = [math]::Min(1280 / $long, 720 / $short) }
        # 粗估：720p 約 2.5 Mbps，其他解析度依像素數換算，另加音訊
        $estMbps = 2.5 * [math]::Pow(($w * $h * $r * $r) / 921600, 0.75) + 0.13
        $estMB = [math]::Min($sizeMB, $estMbps * 1e6 * $sec / 8 / 1MB)
        $pct = 100 * (1 - $estMB / $sizeMB)
        if ($sizeMB -lt $MinSizeMB) { $why = '檔案不大' }
        elseif ($pct -lt $MinSavingPct) { $why = '位元率已經不高' }
        else { $pick = 'Y'; $why = if ($shrink -eq 'Y') { '超過720p且可省空間' } else { '位元率偏高' } }
    }
    [pscustomobject][ordered]@{
        '壓縮(Y/N)'    = $pick
        '縮到720p(Y/N)' = $shrink
        '原因'         = $why
        '大小MB'       = [math]::Round($sizeMB, 1)
        '預估MB'       = if ($null -ne $estMB) { [math]::Round($estMB, 1) } else { '' }
        '預估省%'      = if ($null -ne $pct) { [math]::Round($pct) } else { '' }
        '寬'           = $w
        '高'           = $h
        '片長(分)'     = [math]::Round($sec / 60, 1)
        '位元率Mbps'   = if ($null -ne $mbps) { [math]::Round($mbps, 1) } else { '' }
        '編碼'         = $codec
        '路徑'         = $f.FullName
    }
}
Write-Progress -Activity '掃描影片' -Completed
if (-not $rows) { Write-Host '沒有找到影片。'; return }
$rows = @($rows | Sort-Object @{e = '壓縮(Y/N)'; Descending = $true }, @{e = { $_.'大小MB' - [double]('0' + $_.'預估MB') }; Descending = $true })
$rows | Export-Csv -LiteralPath $List -NoTypeInformation -Encoding UTF8
$y = @($rows | Where-Object { $_.'壓縮(Y/N)' -eq 'Y' })
Write-Host "共 $($rows.Count) 部，推薦壓縮 $($y.Count) 部。"
Write-Host "清單：$List"
