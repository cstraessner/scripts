<#
.SYNOPSIS
Recursively analyzes .dmp files with kd.exe.
.DESCRIPTION
Requires kd.exe in PATH and a nonempty _NT_SYMBOL_PATH. Writes UTF-8 output
and errors to <dump-path>.log, overwriting existing logs. Reports debugger
failures and continues with subsequent dumps unless -ErrorAction Stop is used.
.EXAMPLE
scan-dumps -basedir "C:\dumps" -Verbose
#>

function scan-dumps {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$basedir
    )

    if (!(Test-Path -LiteralPath $basedir -PathType Container -ErrorAction Stop)) {
        throw "Dump directory does not exist or is not a directory: $basedir"
    }

    $kd = Get-Command "kd.exe" -CommandType Application -ErrorAction SilentlyContinue
    if ($null -eq $kd) {
        throw "Unable to find kd.exe in your PATH"
    }

    if ([string]::IsNullOrWhiteSpace($env:_NT_SYMBOL_PATH)) {
        throw "_NT_SYMBOL_PATH must be defined and nonempty"
    }

    $dumplist = Get-ChildItem -LiteralPath $basedir -Recurse -File -Filter '*.dmp' -ErrorAction Stop

    foreach ($dump in $dumplist) {
        Write-Verbose "Processing dump $($dump.FullName)"
        & $kd.Source -c '!analyze -v;q' -z $dump.FullName 2>&1 |
            Out-File -LiteralPath "$($dump.FullName).log" -Encoding utf8 -Force -ErrorAction Stop
        if ($LASTEXITCODE -ne 0) {
            Write-Error "kd.exe failed for '$($dump.FullName)' with exit code $LASTEXITCODE. See '$($dump.FullName).log'."
        }
    }
}
