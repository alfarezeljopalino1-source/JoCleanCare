$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host "1. Building Flutter Web (--release)..."
flutter build web --release
if ($LASTEXITCODE -ne 0) { throw "flutter build web failed" }

Write-Host "2. Building jocleancare-admin (/admin/)..."
Push-Location "$root\jocleancare-admin"
$env:VITE_BASE_PATH = "/admin/"
npx tsc --noEmit
if ($LASTEXITCODE -ne 0) { throw "admin typecheck failed" }
npm run build
if ($LASTEXITCODE -ne 0) { throw "admin build failed" }
Remove-Item Env:VITE_BASE_PATH -ErrorAction SilentlyContinue
Pop-Location

Write-Host "3. Building jocleancare-mitra (/mitra/)..."
Push-Location "$root\jocleancare-mitra"
$env:VITE_BASE_PATH = "/mitra/"
npx tsc --noEmit
if ($LASTEXITCODE -ne 0) { throw "mitra typecheck failed" }
npm run build
if ($LASTEXITCODE -ne 0) { throw "mitra build failed" }
Remove-Item Env:VITE_BASE_PATH -ErrorAction SilentlyContinue
Pop-Location

Write-Host "4. Assembling unified vercel-app bundle..."
$outDir = "$root\vercel-app"
if (Test-Path $outDir) { Remove-Item $outDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$outDir\public\admin", "$outDir\public\mitra", "$outDir\api" | Out-Null

Copy-Item "$root\vercel-template\package.json" "$outDir\package.json" -Force
Copy-Item "$root\vercel-template\vercel.json" "$outDir\vercel.json" -Force
Copy-Item "$root\vercel-template\api\*" "$outDir\api\" -Recurse -Force
Copy-Item "$root\build\web\*" "$outDir\public\" -Recurse -Force
Copy-Item "$root\jocleancare-admin\dist\*" "$outDir\public\admin\" -Recurse -Force
Copy-Item "$root\jocleancare-mitra\dist\*" "$outDir\public\mitra\" -Recurse -Force

Write-Host "Unified Vercel bundle ready at: $outDir"
