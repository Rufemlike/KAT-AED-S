$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$AddonSrc = Join-Path $PSScriptRoot "addons\main"
$KeysSrc = Join-Path $PSScriptRoot "keys"
$OutMod = Join-Path $Root "@AED_S"
$OutAddons = Join-Path $OutMod "addons"
$OutKeys = Join-Path $OutMod "keys"
$ToolsDir = "C:\Program Files (x86)\Steam\steamapps\common\Arma 3 Tools"
$CfgConvert = Join-Path $ToolsDir "CfgConvert\CfgConvert.exe"
$FileBank = Join-Path $ToolsDir "FileBank\FileBank.exe"
$DSSignFile = Join-Path $ToolsDir "DSSignFile\DSSignFile.exe"
$DSCheck = Join-Path $ToolsDir "DSSignFile\DSCheckSignatures.exe"

if (-not (Test-Path $CfgConvert)) { throw "CfgConvert.exe not found at $CfgConvert" }
if (-not (Test-Path $FileBank)) { throw "FileBank.exe not found at $FileBank" }
if (-not (Test-Path $DSSignFile)) { throw "DSSignFile.exe not found at $DSSignFile" }

New-Item -ItemType Directory -Force -Path $OutAddons | Out-Null
New-Item -ItemType Directory -Force -Path $OutKeys | Out-Null

$Stage = Join-Path $env:TEMP "aeds_build_stage\aeds_main"
if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null

& $CfgConvert -bin -dst (Join-Path $Stage "config.bin") (Join-Path $AddonSrc "config.cpp")
if ($LASTEXITCODE -ne 0) { throw "CfgConvert failed" }

Copy-Item (Join-Path $AddonSrc "defines.hpp") $Stage
Copy-Item (Join-Path $AddonSrc "stringtable.xml") $Stage
Copy-Item (Join-Path $AddonSrc "XEH_preInit.sqf") $Stage
Copy-Item (Join-Path $AddonSrc "XEH_postInit.sqf") $Stage
Copy-Item (Join-Path $AddonSrc "`$PBOPREFIX`$") $Stage
Copy-Item (Join-Path $AddonSrc "functions") $Stage -Recurse
Copy-Item (Join-Path $AddonSrc "models") $Stage -Recurse -Exclude "*.png"
Copy-Item (Join-Path $AddonSrc "ui") $Stage -Recurse -Exclude "*.hpp"

# Clean old bisign files before packing/signing
Get-ChildItem $OutAddons -Filter "*.bisign" -ErrorAction SilentlyContinue | Remove-Item -Force

& $FileBank -property prefix=aeds\addons\main -dst $OutAddons $Stage
if ($LASTEXITCODE -ne 0) { throw "FileBank failed" }

$PboPath = Join-Path $OutAddons "aeds_main.pbo"
$PrivKey = Join-Path $KeysSrc "aeds_rufemlike.biprivatekey"
$PubKey = Join-Path $KeysSrc "aeds_rufemlike.bikey"

if ((Test-Path $PrivKey) -and (Test-Path $PubKey)) {
    Copy-Item $PubKey $OutKeys -Force
    & $DSSignFile $PrivKey $PboPath
    if ($LASTEXITCODE -ne 0) { throw "DSSignFile failed" }
    & $DSCheck $OutAddons $OutKeys
    if ($LASTEXITCODE -ne 0) { throw "DSCheckSignatures failed" }
}

Copy-Item (Join-Path $AddonSrc "ui\icon_aeds_ca.paa") (Join-Path $OutMod "aeds_logo_ca.paa") -Force
Remove-Item (Split-Path -Parent $Stage) -Recurse -Force

Write-Host "Build and signing complete: $PboPath"
