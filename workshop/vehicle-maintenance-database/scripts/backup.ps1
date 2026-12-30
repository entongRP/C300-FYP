param([Parameter(Mandatory=$true)][string]$DatabaseHost,[string]$DatabaseUser='postgres',[int]$Port=5432,[string]$DatabaseName='postgres')
$ErrorActionPreference='Stop'
if (-not (Get-Command pg_dump -ErrorAction SilentlyContinue)) { throw 'Install PostgreSQL client tools and add pg_dump to PATH first.' }
$backupDir=Join-Path $PSScriptRoot '..\backups'
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
$backupPath=Join-Path $backupDir ('vehicle-maintenance-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.dump')
# pg_dump prompts for a password. No password appears in shell history or filenames.
$previousSslMode=$env:PGSSLMODE
try {
  $env:PGSSLMODE='require'
  & pg_dump --host=$DatabaseHost --port=$Port --username=$DatabaseUser --dbname=$DatabaseName --password --format=custom --no-owner --no-acl --schema=public --schema=private --file=$backupPath
  if ($LASTEXITCODE -ne 0) { throw 'Backup failed. Check the connection and client version.' }
} finally {
  if ($null -eq $previousSslMode) { Remove-Item Env:PGSSLMODE -ErrorAction SilentlyContinue } else { $env:PGSSLMODE=$previousSslMode }
}
Write-Output ('Application backup created: '+$backupPath)
Write-Output 'This contains personal data and audit history. Store a protected off-site copy.'
Write-Output 'Auth users and Storage objects are not included. Follow docs/OPERATIONS.md for full recovery.'
