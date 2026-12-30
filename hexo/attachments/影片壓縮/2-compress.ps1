# 依清單壓縮「壓縮(Y/N)」為 Y 的影片。原檔不動，新檔放在原資料夾的「壓縮後」子資料夾
# 用法：.\2-compress.ps1        中斷後重跑會跳過已完成的檔案
param(
    [string]$List = (Join-Path $PSScriptRoot '壓縮清單.csv'),
    [int]$Crf = 23,             # 數字越大檔案越小、畫質越差
    [string]$Preset = 'medium'
)
if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) { throw '找不到 ffmpeg，請先安裝並重開終端機。' }
if (-not (Test-Path -LiteralPath $List)) { throw "找不到清單：$List" }

# Excel 另存後可能是 UTF-8 或 Big5，兩種都接受
$bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $List).ProviderPath)
try { $text = (New-Object Text.UTF8Encoding($false, $true)).GetString($bytes).TrimStart([char]0xFEFF) }
catch { $text = [Text.Encoding]::GetEncoding(950).GetString($bytes) }
$all = @($text | ConvertFrom-Csv)
if ($all.Count -eq 0 -or -not $all[0].PSObject.Properties['壓縮(Y/N)'] -or -not $all[0].PSObject.Properties['路徑']) { throw '清單缺少「壓縮(Y/N)」或「路徑」欄位，請確認存成逗號分隔的 CSV。' }
$rows = @($all | Where-Object { "$($_.'壓縮(Y/N)')".Trim() -eq 'Y' })

$n = 0
$result = foreach ($row in $rows) {
    $n++
    $src = $row.'路徑'
    $status = ''; $oldMB = $null; $newMB = $null; $out = ''
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        $status = '找不到原檔'
    } else {
        $f = Get-Item -LiteralPath $src
        $oldMB = [math]::Round($f.Length / 1MB, 1)
        $dir = Join-Path $f.DirectoryName '壓縮後'
        $name = if ($f.Extension -eq '.mp4') { $f.BaseName } else { $f.BaseName + '_' + $f.Extension.TrimStart('.') }
        $out = Join-Path $dir "$name.mp4"
        $tmp = Join-Path $dir "$name.轉檔中.mp4"
        if (Test-Path -LiteralPath $out) {
            $status = '已存在，跳過'
            $newMB = [math]::Round((Get-Item -LiteralPath $out).Length / 1MB, 1)
        } else {
            Write-Host "[$n/$($rows.Count)] $($f.Name)  ($oldMB MB)"
            [void][IO.Directory]::CreateDirectory($dir)
            # 橫式縮到 1280x720 以內、直式縮到 720x1280 以內，不會放大
            $vf = if ("$($row.'縮到720p(Y/N)')".Trim() -eq 'Y') {
                "scale=w='min(iw,if(gt(iw,ih),1280,720))':h='min(ih,if(gt(iw,ih),720,1280))':force_original_aspect_ratio=decrease:force_divisible_by=2"
            } else { 'crop=trunc(iw/2)*2:trunc(ih/2)*2' }
            & ffmpeg -hide_banner -loglevel error -stats -nostdin -y -i $f.FullName -map 0:v:0 -map '0:a?' -map_metadata 0 -vf $vf -c:v libx264 -crf $Crf -preset $Preset -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart $tmp
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $tmp)) {
                $status = '轉檔失敗'
                if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp }
            } else {
                $t = Get-Item -LiteralPath $tmp
                $newMB = [math]::Round($t.Length / 1MB, 1)
                if ($t.Length -ge $f.Length) {
                    Remove-Item -LiteralPath $tmp
                    $status = '沒有變小，不保留新檔'
                } else {
                    $t.LastWriteTime = $f.LastWriteTime
                    Move-Item -LiteralPath $tmp -Destination $out
                    $status = '完成'
                }
            }
        }
    }
    [pscustomobject][ordered]@{ '結果' = $status; '原MB' = $oldMB; '新MB' = $newMB; '原檔' = $src; '新檔' = $out }
}
if (-not $result) { Write-Host '清單裡沒有標 Y 的影片。'; return }
$log = Join-Path $PSScriptRoot ('壓縮結果_{0:yyyyMMdd_HHmmss}.csv' -f (Get-Date))
$result | Export-Csv -LiteralPath $log -NoTypeInformation -Encoding UTF8
$result | Group-Object '結果' | ForEach-Object { Write-Host "$($_.Name)：$($_.Count) 部" }
Write-Host "結果：$log"
