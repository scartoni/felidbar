$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
# BarContext only exposes enabled widgets. Match widget_files.find_widget_file
# for namespaced folders: no built-in fallback, preserve the on-disk spelling.
$root = Join-Path (Split-Path $PSScriptRoot) 'widgets'
$entries = foreach ($folder in Get-ChildItem -LiteralPath $root -Directory) {
    if ($folder.Name -notmatch '^[a-z0-9_-]+\.[a-z0-9_-]+$') { continue }
    $name = $folder.Name.Split('.')[-1] + '.qml'
    $file = $folder.GetFiles($name) | Where-Object Name -EQ $name | Select-Object -First 1
    if (!$file) { continue }
    $manifest = Join-Path $folder.FullName 'manifest.json'
    if (Test-Path -LiteralPath $manifest) {
        try { $info = Get-Content -LiteralPath $manifest -Raw -Encoding UTF8 | ConvertFrom-Json }
        catch { continue }
        if ($info.id -ne $folder.Name) { continue }
    }
    @{ id = $folder.Name; file = $file.Name }
}
ConvertTo-Json -InputObject @{ widgets = @($entries) } -Compress
