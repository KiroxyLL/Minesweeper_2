param([string]$Godot="godot")
$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force build/web | Out-Null
& $Godot --headless --import
if ($LASTEXITCODE) {throw "Import failed"}
foreach($preset in @("Windows Desktop","Web")){
    & $Godot --headless --export-release $preset
    if ($LASTEXITCODE) {throw "Export failed: $preset"}
}
Copy-Item terra.js build/web/
Compress-Archive build/web/* build/Web.zip -Force
$index="build/web/index.html"
$html=Get-Content $index -Raw
if(!$html.Contains("terra.js")){throw "Missing Web service"}
try {
    $html.Replace("<script src='terra.js'>","<script src='/sdk.js'></script><script src='terra.js'>") | Set-Content $index -Encoding utf8
    Compress-Archive build/web/* build/Yandex.zip -Force
} finally {
    $html | Set-Content $index -Encoding utf8
}
