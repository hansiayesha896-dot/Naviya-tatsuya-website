Add-Type -AssemblyName System.Windows.Forms
$Host.UI.RawUI.WindowTitle = "Naviya Creations - Add New Mod"
Write-Host "==================================================" -ForegroundColor Red
Write-Host "      NAVIYA MODS - ADD NEW MOD & IMAGE" -ForegroundColor Red
Write-Host "==================================================" -ForegroundColor Red
Write-Host ""

$title = (Read-Host "Mod Name / Title").Trim() -replace '"', ''
if ([string]::IsNullOrWhiteSpace($title)) {
  Write-Host "No title entered. Cancelled." -ForegroundColor Yellow
  Read-Host "Press Enter to close"
  exit
}

$desc = (Read-Host "Short Description (press Enter for default)").Trim() -replace '"', ''
if ([string]::IsNullOrWhiteSpace($desc)) { $desc = "Custom mod by Naviya Creations" }

Write-Host ""
Write-Host "Category:" -ForegroundColor Cyan
Write-Host "  1 = ETS2 Mods    [Default]"
Write-Host "  2 = Lighting"
Write-Host "  3 = 3D / Blender"
$cIn = (Read-Host "Choice").Trim()
$cat = switch ($cIn) {
  "2" { "lighting" }
  "3" { "blender" }
  default { "ets2" }
}

$link = (Read-Host "Mod Download Link (optional, press Enter to skip)").Trim() -replace '"', ''

Write-Host ""
Write-Host "Select Mod Image from your PC..." -ForegroundColor Cyan
$dlg = New-Object System.Windows.Forms.OpenFileDialog
$dlg.Title = "Select Mod Image"
$dlg.Filter = "Images (*.jpg;*.jpeg;*.png;*.webp)|*.jpg;*.jpeg;*.png;*.webp|All Files (*.*)|*.*"
$imgRel = ""
if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  $src = $dlg.FileName
  $ext = [System.IO.Path]::GetExtension($src)
  $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
  $destName = "mod_" + $stamp + $ext
  $modsDir = Join-Path $PSScriptRoot "mods"
  if (-not (Test-Path $modsDir)) { New-Item -ItemType Directory -Path $modsDir | Out-Null }
  Copy-Item -LiteralPath $src -Destination (Join-Path $modsDir $destName) -Force
  $imgRel = "mods/" + $destName
  Write-Host "Image copied to: $imgRel" -ForegroundColor Green
} else {
  Write-Host "No image selected (will show placeholder)." -ForegroundColor Yellow
}

$file = Join-Path $PSScriptRoot "mods.html"
$txt = [System.IO.File]::ReadAllText($file, [System.Text.UTF8Encoding]::new($false))

$pattern = '(?s)// MODS_START\r?\nconst MODS = (\[.*?\]);\r?\n// MODS_END'
$m = [regex]::Match($txt, $pattern)
if (-not $m.Success) {
  Write-Host "ERROR: Could not find MODS block in mods.html" -ForegroundColor Red
  Read-Host "Press Enter to close"
  exit 1
}

$existing = @([regex]::Matches($m.Groups[1].Value, '\{[^}]+\}') | ForEach-Object {
  $obj = $_.Value
  $et = [regex]::Match($obj, 'title:\s*"([^"]*)"').Groups[1].Value
  $ed = [regex]::Match($obj, 'desc:\s*"([^"]*)"').Groups[1].Value
  $ec = [regex]::Match($obj, 'cat:\s*"([^"]*)"').Groups[1].Value
  $ei = [regex]::Match($obj, 'img:\s*"([^"]*)"').Groups[1].Value
  $el = [regex]::Match($obj, 'link:\s*"([^"]*)"').Groups[1].Value
  if ($ei -ne "" -or $el -ne "") {
    @{ title = $et; desc = $ed; cat = $ec; img = $ei; link = $el }
  }
})

$list = @(@{ title = $title; desc = $desc; cat = $cat; img = $imgRel; link = $link }) + $existing

$lines = $list | ForEach-Object {
  '  { title: "' + $_.title + '", desc: "' + $_.desc + '", cat: "' + $_.cat + '", img: "' + $_.img + '", link: "' + $_.link + '" }'
}

$newBlock = "// MODS_START`r`nconst MODS = [`r`n" + ($lines -join ",`r`n") + "`r`n];`r`n// MODS_END"
$updated = $txt.Substring(0, $m.Index) + $newBlock + $txt.Substring($m.Index + $m.Length)
[System.IO.File]::WriteAllText($file, $updated, [System.Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "DONE! '$title' added to My Mods!" -ForegroundColor Green
Write-Host "Refresh mods.html in your browser to see it." -ForegroundColor Cyan
Write-Host ""
Read-Host "Press Enter to close"
