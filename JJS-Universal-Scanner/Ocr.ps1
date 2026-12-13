param([string]$Session)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
[void][Windows.Storage.Streams.IRandomAccessStreamWithContentType,Windows.Storage.Streams,ContentType=WindowsRuntime]
[void][Windows.Graphics.Imaging.BitmapDecoder,Windows.Graphics.Imaging,ContentType=WindowsRuntime]
[void][Windows.Graphics.Imaging.SoftwareBitmap,Windows.Graphics.Imaging,ContentType=WindowsRuntime]
[void][Windows.Media.Ocr.OcrEngine,Windows.Foundation,ContentType=WindowsRuntime]
[void][Windows.Media.Ocr.OcrResult,Windows.Foundation,ContentType=WindowsRuntime]
[void][Windows.Globalization.Language,Windows.Globalization,ContentType=WindowsRuntime]
$async=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {$_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1} | Select-Object -First 1
function Resolve-Operation($Operation,[type]$Type){
 $task=$async.MakeGenericMethod($Type).Invoke($null,@($Operation))
 if(!$task.Wait(30000)){throw 'OCR timeout'}
 $task.GetAwaiter().GetResult()
}
$frames=Join-Path $Session 'frames'
$items=@(Get-ChildItem -LiteralPath $frames -Filter '*.png' -File | Sort-Object Name)
$n=0;$fail=0
foreach($item in $items){
 if(Test-Path -LiteralPath (Join-Path $Session 'stop')){exit 2}
 $n++
 $out=$item.FullName+'.json'
 if(Test-Path -LiteralPath $out){continue}
 $stream=$bitmap=$null
 try{
  $lang=$item.BaseName.Split('_')[1]
  $engine=[Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new($lang))
  if(!$engine){throw "Missing OCR language $lang"}
  $stream=[System.IO.WindowsRuntimeStreamExtensions]::AsRandomAccessStream([IO.MemoryStream]::new([IO.File]::ReadAllBytes($item.FullName)))
  $decoder=Resolve-Operation ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
  if([Math]::Max($decoder.PixelWidth,$decoder.PixelHeight) -gt [Windows.Media.Ocr.OcrEngine]::MaxImageDimension){throw 'Image too large. Crop before scanning.'}
  $bitmap=Resolve-Operation ($decoder.GetSoftwareBitmapAsync([Windows.Graphics.Imaging.BitmapPixelFormat]::Bgra8,[Windows.Graphics.Imaging.BitmapAlphaMode]::Premultiplied)) ([Windows.Graphics.Imaging.SoftwareBitmap])
  $result=Resolve-Operation ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
  $rows=@(foreach($line in $result.Lines){
    $words=@(foreach($word in $line.Words){$r=$word.BoundingRect;[ordered]@{text=$word.Text;x=$r.X;y=$r.Y;width=$r.Width;height=$r.Height}})
    [ordered]@{text=$line.Text;words=$words}
  })
  $data=[ordered]@{file=$item.Name;category=$item.Name.Split('_')[0];language=$lang;sha256=(Get-FileHash -LiteralPath $item.FullName).Hash;lines=$rows}
  $data | ConvertTo-Json -Depth 9 -Compress | Set-Content -LiteralPath ($out+'.tmp') -Encoding UTF8
  Move-Item -LiteralPath ($out+'.tmp') -Destination $out
  Write-Output "$n/$($items.Count) $($item.Name) lines=$($rows.Count)"
 }catch{
  $fail++; Write-Output "$($item.Name) ERROR $($_.Exception.GetBaseException().Message) $($_.ScriptStackTrace)"
 }finally{if($bitmap){$bitmap.Dispose()};if($stream){$stream.Dispose()}}
}
if($fail){exit 1}


