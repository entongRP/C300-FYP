# Creates a shareable ZIP of this project next to the project folder.
# Needs PowerShell 7 or later, because GetRelativePath is not in Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$rootPath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$archivePath = Join-Path (Split-Path $rootPath -Parent) 'vehicle-maintenance-database.zip'

# Only these files and folders are packaged, so .env and node_modules are left out.
$includePaths = @(
  'README.md'
  'START-HERE.html'
  'INSTALL.sql'
  'deployment.json'
  'package.json'
  'package-lock.json'
  '.gitignore'
  '.env.example'
  'docs'
  'sql'
  'scripts'
  'supabase'
  'tests'
  'types'
  'backups'
)

# A fixed filename in the project parent; replace only this generated archive.
if (Test-Path -LiteralPath $archivePath) { Remove-Item -LiteralPath $archivePath }

$createMode = [System.IO.Compression.ZipArchiveMode]::Create
$compression = [System.IO.Compression.CompressionLevel]::Optimal
$archive = [System.IO.Compression.ZipFile]::Open($archivePath, $createMode)
try {
  foreach ($includePath in $includePaths) {
    $item = Get-Item -LiteralPath (Join-Path $rootPath $includePath) -Force
    $files = if ($item.PSIsContainer) {
      Get-ChildItem -LiteralPath $item.FullName -File -Recurse -Force
    } else {
      @($item)
    }

    foreach ($file in $files) {
      # ZIP entries use forward slashes on every platform.
      $relative = [System.IO.Path]::GetRelativePath($rootPath, $file.FullName).Replace('\', '/')
      # Keep the empty backups folder, but never package a real backup.
      if ($relative.StartsWith('backups/') -and $file.Name -ne '.gitkeep') { continue }
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $relative, $compression) | Out-Null
    }
  }
} finally {
  $archive.Dispose()
}

Write-Output ('Shareable archive created: ' + $archivePath)
Write-Output 'Excluded: .env, node_modules, real backups and test fixture data.'
