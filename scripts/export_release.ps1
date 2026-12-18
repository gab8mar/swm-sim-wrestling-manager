# Script de exportación y subida de binarios para SWM v0.1.0 (Windows 10 y Android)
# Ejecutar desde E:\SWM tras instalar las plantillas de exportación en E:\portable\godot\editor_data\export_templates\4.7.2.stable

param(
	[string]$GodotExe = "E:\portable\godot\Godot_v4.7.2-stable_win64_console.exe",
	[string]$VersionTag = "v0.1.0",
	[switch]$UploadToGitHub
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $GodotExe)) {
	Write-Error "No se encontró Godot en: $GodotExe"
	exit 1
}

$TemplatesDir = "E:\portable\godot\editor_data\export_templates\4.7.2.stable"
if (-not (Test-Path $TemplatesDir)) {
	Write-Error "Faltan las plantillas de exportación en '$TemplatesDir'. Descárgalas desde godotengine/godot (release 4.7.2-stable, archivo Godot_v4.7.2-stable_export_templates.tpz) y extráelas allí."
	exit 1
}

New-Item -ItemType Directory -Path "e:\SWM\builds" -Force | Out-Null

$WinOut = "e:\SWM\builds\SWM-$VersionTag-win64.exe"
$ApkOut = "e:\SWM\builds\SWM-$VersionTag-android.apk"

Write-Host "Exportando Windows 64-bit -> $WinOut"
& $GodotExe --headless --path "e:\SWM" --export-release "Windows Desktop" $WinOut
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Exportando Android APK -> $ApkOut"
& $GodotExe --headless --path "e:\SWM" --export-release "Android" $ApkOut
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($UploadToGitHub) {
	Write-Host "Subiendo artefactos al Release $VersionTag en GitHub..."
	gh release upload $VersionTag $WinOut $ApkOut --clobber
	if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host "Exportación completada correctamente."
