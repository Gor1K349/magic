param([string]$Python = "python")
$ErrorActionPreference = 'Stop'
function Checked([scriptblock]$Action) { & $Action; if ($LASTEXITCODE -ne 0) { throw "Command failed ($LASTEXITCODE)" } }
$photoRoot = $PSScriptRoot
$photoData = Join-Path $photoRoot 'local'
$photoSource = Join-Path $photoData 'TripoSR'
$photoVenv = Join-Path $photoRoot '.venv'
$backend = Get-Content -LiteralPath (Join-Path $photoRoot 'backend.json') -Raw | ConvertFrom-Json
Checked { & $Python -c "import sys,struct; assert sys.version_info[:2]==(3,11) and struct.calcsize('P')==8, 'Install Python 3.11 x64'" }
if (-not (Test-Path -LiteralPath $photoVenv)) { Checked { & $Python -m venv $photoVenv } }
$photoExe = Join-Path $photoVenv 'Scripts\python.exe'
New-Item -Path $photoData -ItemType Directory -Force | Out-Null
if (-not (Test-Path -LiteralPath $photoSource)) { Checked { git clone https://github.com/VAST-AI-Research/TripoSR.git $photoSource } }
$photoHead = & git -C $photoSource rev-parse HEAD 2>$null
if ($photoHead -ne $backend.TripoSR) {
    $photoDirty = & git -C $photoSource status --porcelain --untracked-files=no
    if ($photoDirty) { throw 'TripoSR source contains local changes; use a clean local folder.' }
    Checked { git -C $photoSource checkout --detach $backend.TripoSR }
}
Checked { & $photoExe -m pip install pip==24.3.1 setuptools==75.6.0 wheel==0.45.1 }
Checked { & $photoExe -m pip install torch==2.6.0 torchvision==0.21.0 --index-url https://download.pytorch.org/whl/cu124 }
Checked { & $photoExe -m pip install -r (Join-Path $photoRoot 'requirements.txt') }
Checked { & $photoExe -m pip check }
Checked { & $photoExe (Join-Path $photoRoot 'inference.py') --doctor }
Checked { & $photoExe (Join-Path $photoRoot 'inference.py') --prepare }
& $photoExe -m pip freeze | Set-Content -LiteralPath (Join-Path $photoData 'installed.txt') -Encoding utf8
Write-Host 'Setup complete. Run: node photo/server.cjs'
