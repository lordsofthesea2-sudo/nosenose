$ErrorActionPreference = 'Stop'
$sourcePath = Join-Path $PSScriptRoot 'main.luau'
$imagePath = Join-Path $PSScriptRoot 'lasquintilizas.jpg'
$outputPath = Join-Path $PSScriptRoot 'LasQuintillizasAimbots.luau'
$source = [System.IO.File]::ReadAllText($sourcePath)
$image = [System.IO.File]::ReadAllBytes($imagePath)
if ($image.Length -eq 0 -or $image.Length -gt 10MB) {
    throw 'La imagen debe tener entre 1 byte y 10 MB.'
}
$marker = 'BACKGROUND_DATA = "",'
if (-not $source.Contains($marker)) {
    throw 'No se encuentra el campo BACKGROUND_DATA.'
}
$encoded = [System.Convert]::ToBase64String($image)
$output = $source.Replace($marker, ('BACKGROUND_DATA = "' + $encoded + '",'))
[System.IO.File]::WriteAllText($outputPath, $output, [System.Text.UTF8Encoding]::new($false))
Write-Output "Generado: $outputPath"
