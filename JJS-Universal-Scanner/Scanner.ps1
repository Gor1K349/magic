param([switch]$SelfTest)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing,System.Windows.Forms
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class PanelWindow {
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out Box b);
 [StructLayout(LayoutKind.Sequential)] public struct Box {public int L,T,R,B;}
}
"@
[void][PanelWindow]::SetProcessDPIAware()
[Windows.Forms.Application]::EnableVisualStyles()
$root=Join-Path $PSScriptRoot 'sessions'
$script:recording=$false;$script:job=$null;$script:region=$null
$script:session=$null
$form=[Windows.Forms.Form]::new()
$form.Text='JJS  |  Universal Scanner  0.3'
$form.ClientSize=[Drawing.Size]::new(736,548)
$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
$form.StartPosition='CenterScreen';$form.Font=[Drawing.Font]::new('Segoe UI',10)
function New-Control($kind,$title,$x,$y,$width,$height){
 $c=New-Object "Windows.Forms.$kind"
 $c.Text=$title;$c.SetBounds($x,$y,$width,$height);$form.Controls.Add($c);return $c
}
function New-Button($title,$x,$y,$width,$action){
 $b=New-Control Button $title $x $y $width 36
 $b.Add_Click($action)
 return $b
}
function Show-Status($message){$log.AppendText("$message"+[Environment]::NewLine)}
function Set-Session($folder){
 $script:session=$folder
 foreach($sub in 'frames','inputs'){[void][IO.Directory]::CreateDirectory((Join-Path $folder $sub))}
 $label.Text=Split-Path $folder -Leaf
 $script:seen=@{}
 foreach($f in Get-ChildItem -LiteralPath (Join-Path $folder 'frames') -Filter '*.png' -File){
  $k=($f.BaseName.Split('_')[0..1] -join '_')+'_'+$f.BaseName.Split('_')[-1]
  $script:seen[$k]=$true
 }
 $script:region=$null;$script:duplicates=0
 Show-Status "Сессия $folder"
}
function New-Session{
 Set-Session (Join-Path $root (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
}
function Get-Box($h){
 $b=[PanelWindow+Box]::new()
 if(![PanelWindow]::GetWindowRect($h,[ref]$b)){throw 'Нет окна'}
 return [Drawing.Rectangle]::FromLTRB($b.L,$b.T,$b.R,$b.B)
}
function Select-Panel{
 $form.Hide()
 try{
  Start-Sleep -Seconds 4
  $script:target=[PanelWindow]::GetForegroundWindow()
  $script:bounds=Get-Box $script:target
  $script:region=$null
  $overlay=[Windows.Forms.Form]::new()
  $overlay.StartPosition='Manual';$overlay.FormBorderStyle='None';$overlay.Bounds=$script:bounds
  $overlay.TopMost=$true;$overlay.BackColor=[Drawing.Color]::Black;$overlay.Opacity=0.38
  $overlay.Cursor=[Windows.Forms.Cursors]::Cross;$overlay.KeyPreview=$true
  $script:origin=$null;$script:rect=[Drawing.Rectangle]::Empty
  $overlay.Add_KeyDown({if($_.KeyCode -eq 'Escape'){$overlay.Close()}})
  $overlay.Add_MouseDown({$script:origin=$_.Location})
  $overlay.Add_MouseMove({
   if($null -ne $script:origin){
    $a=$script:origin;$p=$_.Location
    $script:rect=[Drawing.Rectangle]::FromLTRB([math]::Min($a.X,$p.X),[math]::Min($a.Y,$p.Y),[math]::Max($a.X,$p.X),[math]::Max($a.Y,$p.Y))
    $overlay.Invalidate()
   }
  })
  $overlay.Add_Paint({$_.Graphics.DrawRectangle([Drawing.Pens]::Cyan,$script:rect)})
  $overlay.Add_MouseUp({
   $r=$script:rect
   if($r.Width -ge 40 -and $r.Height -ge 20 -and $overlay.ClientRectangle.Contains($r) -and [math]::Max($r.Width,$r.Height) -le 2600){
    $r.Offset($overlay.Left,$overlay.Top)
    if([Windows.Forms.SystemInformation]::VirtualScreen.Contains($r)){$script:region=$r}
   }
   $overlay.Close()
  })
  [void]$overlay.ShowDialog();$overlay.Dispose()
  if($script:region){Show-Status "Область $script:region"}else{Show-Status 'Область не выбрана. Максимальная сторона 2600 px.'}
 }finally{$form.Show();$form.Activate()}
}
function Save-Frame([Drawing.Bitmap]$image){
 $mem=[IO.MemoryStream]::new();$sha=[Security.Cryptography.SHA256]::Create()
 try{
  $image.Save($mem,[Drawing.Imaging.ImageFormat]::Png)
  $bytes=$mem.ToArray()
  $digest=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')
  $group=$category.Text+'_'+$language.Text
  $key=$group+'_'+$digest
  if($script:seen.ContainsKey($key)){$script:duplicates++;return}
  $name=$group+'_'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+'_'+$digest+'.png'
  [IO.File]::WriteAllBytes((Join-Path $script:session "frames\$name"),$bytes)
  $script:seen[$key]=$true
 }finally{$mem.Dispose();$sha.Dispose()}
}
function Test-Target{
 return (([PanelWindow]::GetForegroundWindow() -eq $script:target) -and (Get-Box $script:target).Equals($script:bounds))
}
function Capture-Panel{
 if(!(Test-Target)){throw 'Фокус или границы окна изменились'}
 $r=$script:region
 $image=[Drawing.Bitmap]::new($r.Width,$r.Height)
 try{
  $g=[Drawing.Graphics]::FromImage($image)
  try{$g.CopyFromScreen($r.Location,[Drawing.Point]::Empty,$r.Size)}finally{$g.Dispose()}
  if(Test-Target){Save-Frame $image}
 }finally{$image.Dispose()}
}
function Import-Items($pictures){
 $d=[Windows.Forms.OpenFileDialog]::new();$d.Multiselect=$true
 if($pictures){$d.Filter='Images|*.png;*.jpg;*.jpeg;*.bmp'}else{$d.Filter='Exports|*.txt;*.json'}
 if($d.ShowDialog() -eq 'OK'){
  $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
  $n=0
  foreach($file in ($d.FileNames | Sort-Object)){
   $n++
   if($pictures){
    $img=[Drawing.Bitmap]::new($file)
    try{Save-Frame $img}finally{$img.Dispose()}
   }else{
    $name=$category.Text+'_'+$stamp+'_'+$n.ToString('D5')+'_'+[IO.Path]::GetFileName($file)
    [IO.File]::Copy($file,(Join-Path $script:session "inputs\$name"))
   }
  }
  Show-Status "Обработано файлов $n. Кадров в сессии $($script:seen.Count). Нажми «Собрать базу»."
 }
 $d.Dispose()
}
function Set-Lock($busy){
 foreach($c in $form.Controls){if($c -is [Windows.Forms.Button] -or $c -is [Windows.Forms.ComboBox]){$c.Enabled=!$busy}}
 $stopButton.Enabled=$busy
}
function Stop-Capture{
 $script:recording=$false;Set-Lock $false
 Show-Status "Запись остановлена. Кадров $($script:seen.Count), пропущено повторов $script:duplicates."
}
function Start-Index{
 if(!(Get-Command node.exe -ErrorAction SilentlyContinue)){throw 'Нужен Node.js 24'}
 $dir=$script:session
 if(Test-Path -LiteralPath "$dir\stop"){
  Move-Item -LiteralPath "$dir\stop" -Destination "$dir\stopped-$([guid]::NewGuid()).txt"
 }
 $script:report=Join-Path $dir ('process-'+[guid]::NewGuid().ToString()+'.log')
 $script:job=Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','RemoteSigned','-File',('"' + $PSScriptRoot + '\Worker.ps1"'),('"'+$dir+'"')) -RedirectStandardOutput $script:report -RedirectStandardError ($script:report+'.err') -PassThru
 [void]$script:job.Handle
 Set-Lock $true;Show-Status 'Обработка кадров и файлов...'
}
function New-List($x,$width,$items){
 $c=New-Control ComboBox '' $x 84 $width 30
 $c.DropDownStyle='DropDownList';$c.Items.AddRange([object[]]$items);$c.SelectedIndex=0;return $c
}
$label=New-Control Label '' 18 16 260 28
[void](New-Button 'Новая сессия' 299 9 135 {New-Session})
[void](New-Button 'Возобновить' 438 9 135 {
 $d=[Windows.Forms.FolderBrowserDialog]::new();$d.SelectedPath=$root
 if($d.ShowDialog() -eq 'OK'){
  if((Split-Path $d.SelectedPath -Parent) -eq $root -and (Test-Path -LiteralPath "$($d.SelectedPath)\frames")){Set-Session $d.SelectedPath}
  else{Show-Status 'Выбери папку сессии внутри sessions.'}
 }
 $d.Dispose()
})
[void](New-Button 'Папка' 577 9 140 {Invoke-Item -LiteralPath $script:session})
[void](New-Control Label 'Раздел редактора' 18 59 240 25)
[void](New-Control Label 'Язык OCR' 301 59 150 25)
[void](New-Control Label 'Интервал записи' 472 59 190 25)
$category=New-List 18 270 ('SkillBuilder Character Moveset Timeline Special Awakening Animations Sounds NativeVFX Particles Meshes Textures Logic Map Branches Tags Conditions Decals Mechanics Properties Other'.Split(' '))
$language=New-List 301 151 @('en-US','ru')
$delay=New-List 472 245 @('750 ms','1500 ms','3000 ms')
$delay.SelectedIndex=1
[void](New-Control Label 'После выбора области переключись на редактор за 4 с. На затемнении обведи панель мышью. После старта снова вернись в редактор за 4 с. Для остановки переключись обратно.' 18 130 697 53)
[void](New-Button '1   Выбрать область' 18 187 195 {Select-Panel})
[void](New-Button '2   Начать запись' 217 187 186 {
 if(!$script:region){Show-Status 'Сначала выбери область.';return}
 $script:next=[DateTime]::UtcNow.AddSeconds(4)
 $script:recording=$true;Set-Lock $true;Show-Status 'Вернись к выбранному окну. Запись через 4 секунды.'
})
$stopButton=New-Button 'Стоп' 407 187 106 {
 if($script:recording){Stop-Capture}
 elseif($script:job){[IO.File]::WriteAllText("$script:session\stop",'stop'); Show-Status 'Остановка после кадра. Индексация завершается полностью.'}
}
$stopButton.Enabled=$false
[void](New-Button '3   Собрать базу' 513 187 204 {Start-Index})
[void](New-Button 'Импорт скриншотов' 18 230 223 {Import-Items $true})
[void](New-Button 'Добавить TXT / JSON' 245 230 225 {Import-Items $false})
[void](New-Button 'Сохранить ZIP' 474 230 243 {
 $zip=$script:session+'-'+(Get-Date -Format 'HHmmssfff')+'.zip'
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 [IO.Compression.ZipFile]::CreateFromDirectory($script:session,$zip)
 Show-Status "ZIP создан $zip"
})
[void](New-Button 'Сравнить снимки' 18 274 223 {Start-Index})
[void](New-Button 'Отчёт TXT' 245 274 225 {
 $r=Get-ChildItem -LiteralPath $script:session -Directory -Filter 'index-*' | Sort-Object Name -Descending | Select-Object -First 1
 if(!$r -or !(Test-Path -LiteralPath ($r.FullName+'\report.txt'))){Show-Status 'Сначала собери базу.';return}
 Invoke-Item -LiteralPath ($r.FullName+'\report.txt')
})
[void](New-Button 'Очистить без удаления' 474 274 243 {New-Session})
$log=New-Control TextBox '' 18 323 699 204
$log.Multiline=$true;$log.Height=204;$log.ReadOnly=$true;$log.ScrollBars='Vertical'
$log.BackColor=[Drawing.Color]::FromArgb(25,30,40);$log.ForeColor=[Drawing.Color]::White
$log.Font=[Drawing.Font]::new('Consolas',10)
$timer=[Windows.Forms.Timer]::new();$timer.Interval=200
$timer.Add_Tick({
 if($script:recording -and [DateTime]::UtcNow -ge $script:next){
  try{
   Capture-Panel
   $script:next=[DateTime]::UtcNow.AddMilliseconds(@(750,1500,3000)[$delay.SelectedIndex])
   if($script:seen.Count -ge 1500){Show-Status 'Лимит записи 1500 кадров на сессию.';Stop-Capture}
  }catch{Show-Status $_.Exception.Message;Stop-Capture}
 }
 if($script:job){
  if($script:job.HasExited){
   $script:job.WaitForExit()
   Show-Status (Get-Content -LiteralPath $script:report -Raw -Encoding UTF8)
   Show-Status (Get-Content -LiteralPath ($script:report+'.err') -Raw -Encoding UTF8)
   Show-Status "Код завершения $($script:job.ExitCode). Проверь manifest.json и errors.json."
   $script:job.Dispose();$script:job=$null;Set-Lock $false
  }else{$label.Text='OCR  '+@(Get-ChildItem -LiteralPath "$script:session\frames" -Filter '*.png.json').Count+' / '+$script:seen.Count}
 }
})
$form.Add_FormClosing({if($script:job){$_.Cancel=$true;Show-Status 'Дождись конца индексации или нажми Стоп.'}})
if($SelfTest){
 Set-Session (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))
 $img=[Drawing.Bitmap]::new(100,100)
 try{Save-Frame $img;Save-Frame $img}finally{$img.Dispose()}
 if($script:seen.Count -ne 1 -or $script:duplicates -ne 1){throw 'Deduplication failed'}
 Start-Index
 if(!$script:job.WaitForExit(45000)){throw 'Timeout'}
 $script:job.WaitForExit()
 Get-Content -LiteralPath $script:report -Encoding UTF8
 Get-Content -LiteralPath ($script:report+'.err')
 if($script:job.ExitCode -ne 0){throw 'Background job failed'}
 $script:job.Dispose()
 'Form created; deduplication and indexing passed'
 exit 0
}
[Windows.Forms.Application]::add_ThreadException({param($sender,$eventArgs) Show-Status $eventArgs.Exception.Message})
New-Session
$timer.Start()
[void]$form.ShowDialog()
$timer.Dispose();$form.Dispose()

