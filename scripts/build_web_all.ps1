param(
  [switch]$UseEmulators
)

$ErrorActionPreference = 'Stop'

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$distDir = Join-Path $repoRoot 'hosting\dist'
$hubDir = Join-Path $repoRoot 'hosting\hub'

$defineArgs = @()
if ($UseEmulators) {
  $defineArgs += '--dart-define=USE_EMULATORS=true'
  Write-Host 'Compilando aplicaciones web con USE_EMULATORS=true...' -ForegroundColor Yellow
} else {
  Write-Host 'Compilando aplicaciones web para altiro-staging...' -ForegroundColor Cyan
}

$apps = @(
  @{ Name = 'altiro';   Path = 'apps\altiro';   BaseHref = '/altiro/';   Out = 'altiro' },
  @{ Name = 'partners'; Path = 'apps\partners'; BaseHref = '/partners/'; Out = 'partners' },
  @{ Name = 'kds';      Path = 'apps\kds';      BaseHref = '/kds/';      Out = 'kds' }
)

if (Test-Path $distDir) {
  Remove-Item -Recurse -Force $distDir
}
New-Item -ItemType Directory -Force -Path $distDir | Out-Null

# 1. Copiar portada del hub en la raíz de hosting/dist
Write-Host '==> Copiando portada hosting/hub...' -ForegroundColor Green
Copy-Item -Recurse -Force (Join-Path $hubDir '*') $distDir

# 2. Compilar cada app Flutter web con su base-href y copiar artefactos
foreach ($app in $apps) {
  $appFullPath = Join-Path $repoRoot $app.Path
  Write-Host "==> Compilando $($app.Name) (--base-href $($app.BaseHref))..." -ForegroundColor Green
  Push-Location $appFullPath
  try {
    & flutter build web --release --base-href $app.BaseHref @defineArgs
    if ($LASTEXITCODE -ne 0) {
      throw "Error compilando $($app.Name) (exit $LASTEXITCODE)"
    }
  } finally {
    Pop-Location
  }

  $targetSubdir = Join-Path $distDir $app.Out
  New-Item -ItemType Directory -Force -Path $targetSubdir | Out-Null
  Copy-Item -Recurse -Force (Join-Path $appFullPath 'build\web\*') $targetSubdir
}

Write-Host ''
Write-Host 'Build web unificado completado en hosting/dist:' -ForegroundColor Cyan
Write-Host '  /          -> Hub web altiro'
Write-Host '  /altiro/   -> altiro (comensal)'
Write-Host '  /partners/ -> altiro Partners (administración)'
Write-Host '  /kds/      -> altiro KDS (cocina)'
Write-Host ''
Write-Host 'Para desplegar a staging ejecuta:' -ForegroundColor Yellow
Write-Host '  firebase deploy --only hosting --project altiro-staging'
