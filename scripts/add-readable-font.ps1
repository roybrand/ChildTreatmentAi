# Adds the easy-to-read Hebrew font to the app, so the support "גופן קל לקריאה" can be offered.
#
# Run this once on a computer that can reach github.com:
#
#     powershell -ExecutionPolicy Bypass -File scripts\add-readable-font.ps1
#
# The font is Alef (alef.hagilda.com), a Hebrew and Latin font drawn for reading on screens, with open,
# clearly different letter shapes. It is free under the SIL Open Font License 1.1, which allows bundling it in
# an app; the licence file is bundled with it and shown on the app's licences page. Alef comes as separate
# regular and bold files, so bold text stays bold on every platform.
#
# What it does:
#   1. Downloads Alef-Regular.ttf, Alef-Bold.ttf, and OFL.txt from the Google Fonts repository into
#      mobile/assets/fonts/readable/, and checks that each font file really is a font.
#   2. Adds the font, family 'ReadableHebrew', and the licence file to mobile/pubspec.yaml.
#   3. Sets readableFontBundled to true in mobile/lib/widgets/supports.dart, which offers the support.
#   4. Runs the analyzer and the app tests.
#
# It is safe to run again: a step that is already done is skipped.
# It changes nothing outside the mobile folder and prints what it did.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$mobile = Join-Path $root 'mobile'
$fonts = Join-Path $mobile 'assets\fonts\readable'
$pubspecPath = Join-Path $mobile 'pubspec.yaml'
$supportsPath = Join-Path $mobile 'lib\widgets\supports.dart'
$utf8 = [Text.UTF8Encoding]::new($false)
$source = 'https://raw.githubusercontent.com/google/fonts/main/ofl/alef'

function Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host "`nFAILED: $text" -ForegroundColor Red; exit 1 }

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { Fail 'flutter is not on the PATH.' }
if (-not (Test-Path $pubspecPath)) { Fail "Cannot find $pubspecPath." }
if (-not (Test-Path $supportsPath)) { Fail "Cannot find $supportsPath." }

# ---- 1. The font files ----
Step '1/4 Downloading Alef'
New-Item -ItemType Directory -Force -Path $fonts | Out-Null
foreach ($file in 'Alef-Regular.ttf', 'Alef-Bold.ttf', 'OFL.txt') {
    $target = Join-Path $fonts $file
    if (Test-Path $target) {
        Write-Host "$file is already there."
        continue
    }
    try {
        Invoke-WebRequest -Uri "$source/$file" -OutFile $target -UseBasicParsing
    } catch {
        if (Test-Path $target) { Remove-Item $target }
        Fail "Could not download $source/$file. Check that this computer can reach github.com, then run the script again."
    }
    if ($file.EndsWith('.ttf')) {
        # A TrueType font starts with 00 01 00 00, or with 'true'. Anything else is an error page.
        $head = [IO.File]::ReadAllBytes($target)[0..3]
        $isFont = (($head[0] -eq 0) -and ($head[1] -eq 1) -and ($head[2] -eq 0) -and ($head[3] -eq 0)) -or
                  ([Text.Encoding]::ASCII.GetString($head) -eq 'true')
        if (-not $isFont) {
            Remove-Item $target
            Fail "$file did not download as a font. The file in the Google Fonts repository may have moved."
        }
    } elseif (-not ((Get-Content $target -Raw) -match 'SIL OPEN FONT LICENSE')) {
        Remove-Item $target
        Fail 'OFL.txt is not the SIL Open Font License. The file in the Google Fonts repository may have moved.'
    }
    Write-Host "Downloaded $file."
}

# ---- 2. pubspec.yaml ----
Step '2/4 Adding the font to pubspec.yaml'
$pubspec = [IO.File]::ReadAllText($pubspecPath).Replace("`r`n", "`n")
if ($pubspec -match '(?m)^\s+- family: ReadableHebrew') {
    Write-Host 'Already in pubspec.yaml.'
} else {
    if ($pubspec -match '(?m)^  (fonts|assets):') {
        Fail 'pubspec.yaml already has a fonts or assets section. Add the font by hand: see the block in this script.'
    }
    $block = @'
  uses-material-design: true

  # The easy-to-read font, Alef, under the SIL Open Font License. Added by scripts/add-readable-font.ps1.
  assets:
    - assets/fonts/readable/OFL.txt
  fonts:
    - family: ReadableHebrew
      fonts:
        - asset: assets/fonts/readable/Alef-Regular.ttf
        - asset: assets/fonts/readable/Alef-Bold.ttf
          weight: 700
'@
    $block = $block.Replace("`r`n", "`n").TrimEnd()
    if (-not $pubspec.Contains('  uses-material-design: true')) { Fail 'Cannot find "uses-material-design: true" in pubspec.yaml.' }
    $pubspec = $pubspec.Replace('  uses-material-design: true', $block)
    [IO.File]::WriteAllText($pubspecPath, $pubspec, $utf8)
    Write-Host 'Added.'
}

# ---- 3. Offer the support ----
Step '3/4 Offering the support'
$supports = [IO.File]::ReadAllText($supportsPath)
if ($supports.Contains('const readableFontBundled = true;')) {
    Write-Host 'Already offered.'
} elseif ($supports.Contains('const readableFontBundled = false;')) {
    [IO.File]::WriteAllText($supportsPath, $supports.Replace('const readableFontBundled = false;', 'const readableFontBundled = true;'), $utf8)
    Write-Host 'readableFontBundled is now true.'
} else {
    Fail "Cannot find readableFontBundled in $supportsPath."
}

# ---- 4. Check ----
Step '4/4 Analyzer and tests'
Push-Location $mobile
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) { Fail 'flutter pub get failed.' }
    dart analyze lib test
    if ($LASTEXITCODE -ne 0) { Fail 'The analyzer found problems.' }
    flutter test
    if ($LASTEXITCODE -ne 0) { Fail 'Some tests failed.' }
} finally { Pop-Location }

Write-Host "`nDone. The easy-to-read font support (readable-font) is now offered. Commit mobile/assets/fonts/readable, pubspec.yaml, and supports.dart." -ForegroundColor Green
