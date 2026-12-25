# Elevate to admin because system profile path requires administrator privileges
. "$PSScriptRoot\Invoke-AsAdmin.ps1"
$shouldStop = Invoke-AsAdmin -ScriptPath $PSCommandPath -UseX86 $true
if ($shouldStop) {
    return
}

$arch = if ([Environment]::Is64BitProcess) { "x64 (64-bit)" } else { "x86 (32-bit)" }
Write-Host "== PowerShell process: $arch ==" -ForegroundColor Cyan


### Returns the real path for a given path (resolves junctions and symbolic links) ###
function Resolve-RealPath {
  param([string]$Path)

  $linkTarget = (Get-Item $Path).Target
  if ($linkTarget -is [array] -and $linkTarget.Count -gt 0) {
    return $linkTarget[0]
  }
  return $Path
}


### Tests ###
# Regular path: no admin rights required
Write-Host "== Regular folder =="
Resolve-RealPath -Path "C:\Regular_Folder"

# System profile path: requires admin rights
Write-Host "== System profile path =="
Resolve-RealPath -Path "C:\Windows\System32\config\systemprofile\.m2-test-folder"

# Junction
Write-Host "== Junction link =="
Resolve-RealPath -Path "C:\Maven-Junction"

# Symbolic link
Write-Host "== Symbolic link =="
Resolve-RealPath -Path "C:\Maven-Symlink"
