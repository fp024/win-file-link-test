# Checks whether the current process has administrator privileges.
# If not, re-launches the specified script elevated.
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
        # Fixed path for 32-bit PowerShell (Windows Server 2022 / Windows 10 & 11)
        $exe = "C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
    } else {
        $exe = if (Get-Command pwsh -ErrorAction SilentlyContinue) { "pwsh" } else { "powershell" }
    }

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )

    $shouldStop = $false

    if (-not $isAdmin) {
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
            Write-Warning "Elevated launch was cancelled or failed. The original script will stop."
            $shouldStop = $true
        }
    }

    return $shouldStop
}
