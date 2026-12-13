param([string]$Session)
$ErrorActionPreference='Stop'
[Console]::InputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
& "$PSScriptRoot\Ocr.ps1" $Session
$ocr=if($null -eq $LASTEXITCODE){0}else{$LASTEXITCODE}
if($ocr -eq 2){exit 2}
& node.exe "$PSScriptRoot\index.cjs" $Session
$index=$LASTEXITCODE
Write-Output "OCR exit $ocr / index exit $index"
if($ocr -or $index){exit 1}
exit 0

