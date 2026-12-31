#requires -PSEdition Core

# A whole-estate Xmip.Test.Module run has more module names than Windows can
# carry in an encoded command line. The detached shell carries the script
# through a temporary file and removes it before running any of it.
BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
}

Describe 'A detached shell carries a whole-estate script' {
    It 'runs beyond command-line capacity and removes its transfer file before running' {
        [string] $transfer = Join-Path -Path $TestDrive -ChildPath "Transfer ' [1].tmp"
        [string] $log = Join-Path -Path $TestDrive -ChildPath 'detached.log'
        [IO.File]::WriteAllText($transfer, '')

        InModuleScope Xmip -Parameters @{ Transfer = $transfer; Log = $log } {
            param([string] $Transfer, [string] $Log)
            Mock Initialize-XmipAudit { }
            Mock Initialize-XmipRuntimeDirectory { }
            Mock New-TemporaryFile { Get-Item -LiteralPath $Transfer }
            [string] $literal = ConvertTo-XmipLiteral -Text $Transfer
            [string] $script = ('# a module in the estate' + "`n") * 2000
            $script += "Test-Path -LiteralPath $literal; 'all modules · checked'; exit 0"
            $script.Length | Should-BeGreaterThan 32767
            [Diagnostics.Process] $process = Start-XmipDetachedShell -Script $script -Log $Log

            try {
                $process.WaitForExit(30000) | Should-BeTrue
                $process.ExitCode | Should-Be 0
                @(Get-Content -LiteralPath $Log) |
                    Should-BeCollection @('False', 'all modules · checked')
                Test-Path -LiteralPath $Transfer | Should-BeFalse
            }
            finally {
                if (-not $process.HasExited) {
                    $process.Kill($true)
                }
                $process.Dispose()
            }
        }
    }

    It 'removes its transfer file if the process cannot start' {
        [string] $transfer = Join-Path -Path $TestDrive -ChildPath 'failed.tmp'
        [IO.File]::WriteAllText($transfer, '')

        InModuleScope Xmip -Parameters @{ Transfer = $transfer; Area = [string] $TestDrive } {
            param([string] $Transfer, [string] $Area)
            Mock Initialize-XmipAudit { }
            Mock Initialize-XmipRuntimeDirectory { }
            Mock New-TemporaryFile { Get-Item -LiteralPath $Transfer }
            Mock Start-XmipHiddenProcess {
                throw [System.InvalidOperationException]::new('cannot start')
            }

            [string] $log = Join-Path -Path $Area -ChildPath 'failed.log'
            $null = { Start-XmipDetachedShell -Script "'not started'" -Log $log } |
                Should-Throw -ExceptionMessage '*cannot start*'
            Test-Path -LiteralPath $Transfer | Should-BeFalse
        }
    }
}
