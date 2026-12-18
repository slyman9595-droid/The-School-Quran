@echo off
chcp 65001 >nul
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-Content -Raw -LiteralPath $env:SELF; iex $s.Substring($s.LastIndexOf('#PS#')+4)"
pause
exit /b
#PS#
$ErrorActionPreference='Stop'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$root=Join-Path (Split-Path $env:SELF) 'data'
$audio=Join-Path $root 'audio'
New-Item -ItemType Directory -Force -Path $audio | Out-Null
function Client { $w=New-Object Net.WebClient; $w.Encoding=[Text.Encoding]::UTF8; $w.Headers.Add('User-Agent','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0 Safari/537.36'); $w }
function Get-Mp3($name) {
  $f=Join-Path $audio $name
  if(Test-Path -LiteralPath $f){return}
  (Client).DownloadFile("https://everyayah.com/data/Muhammad_Ayyoub_128kbps/$name","$f.tmp")
  Move-Item -LiteralPath "$f.tmp" -Destination $f -Force
}
try {
  Write-Host 'Downloading fonts...'
  $css=(Client).DownloadString('https://fonts.googleapis.com/css2?family=Tajawal:wght@500;800&family=Aref+Ruqaa:wght@700&family=Amiri:wght@700&family=Amiri+Quran&display=swap')
  $css+="`n@font-face{font-family:Hafs;src:url(https://verses.quran.foundation/fonts/quran/hafs/uthmanic_hafs/UthmanicHafs1Ver18.woff2)}"
  $urls=[regex]::Matches($css,'https://[^)]+') | ForEach-Object { $_.Value } | Select-Object -Unique
  foreach($u in $urls){ $css=$css.Replace($u,'data:font/woff2;base64,'+[Convert]::ToBase64String((Client).DownloadData($u))) }
  [IO.File]::WriteAllText((Join-Path $root 'fonts.css'),$css)

  Get-Mp3 '001001.mp3'
  $q=[ordered]@{}
  foreach($n in 58..78){
    Write-Host "Surah $n (last is 78)..."
    $verses=@(); $page=1
    while($page){
      $d=(Client).DownloadString("https://api.quran.com/api/v4/verses/by_chapter/$n`?fields=text_qpc_hafs&per_page=50&page=$page") | ConvertFrom-Json
      $verses+=@($d.verses | ForEach-Object { $_.text_qpc_hafs })
      $page=$d.pagination.next_page
    }
    $q["$n"]=$verses
    foreach($a in 1..$verses.Count){ Get-Mp3 ('{0:D3}{1:D3}.mp3' -f $n,$a) }
  }
  [IO.File]::WriteAllText((Join-Path $root 'quran.js'),'window.QURAN='+($q | ConvertTo-Json -Depth 4 -Compress)+';')
  Write-Host 'DONE. You can now open mushaf-grade3.html without internet.' -ForegroundColor Green
} catch {
  Write-Host "ERROR: $_" -ForegroundColor Red
  Write-Host 'Check the internet connection and run this file again. It will continue where it stopped.'
}
