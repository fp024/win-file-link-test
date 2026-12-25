# Checks whether the current process has administrator privileges.
# Re-launches the specified script if it needs elevation or the requested bitness.
# Returns $true when the calling script should stop, or $false when it can continue.
#
# Usage:
#   . "$PSScriptRoot\Invoke-AsAdmin.ps1"
#   $shouldStop = Invoke-AsAdmin -ScriptPath $PSCommandPath
#   if ($shouldStop) { return }

function Invoke-AsAdmin {
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        # Default: $true (32-bit) to reproduce Jenkins x86 environment
        # Pass $false to run as 64-bit
        [bool]$UseX86 = $true
    )

    if ($UseX86) {
        if ([Environment]::Is64BitOperatingSystem) {
            $exe = Join-Path $env:WINDIR "SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
        } else {
            $exe = Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe"
        }
    } else {
        if (-not [Environment]::Is64BitOperatingSystem) {
            throw "A 64-bit PowerShell process cannot be started on this 32-bit operating system."
        }

        # Sysnative bypasses WOW64 redirection when launching 64-bit PowerShell from x86.
        $windowsDirectory = if ([Environment]::Is64BitProcess) { "System32" } else { "Sysnative" }
        $exe = Join-Path $env:WINDIR "$windowsDirectory\WindowsPowerShell\v1.0\powershell.exe"
    }

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
    $hasTargetBitness = if ($UseX86) {
        -not [Environment]::Is64BitProcess
    } else {
        [Environment]::Is64BitProcess
    }

    $shouldStop = $false

    if (-not $isAdmin -or -not $hasTargetBitness) {
        $resolvedScriptPath = (Resolve-Path -LiteralPath $ScriptPath -ErrorAction Stop).Path
        $argumentList = @(
            "-NoExit"
            "-ExecutionPolicy"
            "Bypass"
            "-File"
            ('"{0}"' -f $resolvedScriptPath)
        )

        try {
            Start-Process -FilePath $exe -ArgumentList $argumentList -Verb RunAs -ErrorAction Stop
            $shouldStop = $true
        }
        catch {
            Write-Warning "The target PowerShell launch was cancelled or failed. The original script will stop."
            $shouldStop = $true
        }
    }

    return $shouldStop
}
