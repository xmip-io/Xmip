using namespace System.Collections.Generic

function Stop-XmipOperationWeb {
    <#
        .SYNOPSIS
            Stops Xmip web monitors — the ones given, or every one on the
            machine.

        .PARAMETER Web
            The hosts to stop, from Get-XmipOperationWeb.

        .PARAMETER Id
            The process ids of the hosts to stop.

        .EXAMPLE
            Stop-XmipOperationWeb

        .EXAMPLE
            Get-XmipOperationWeb | Where-Object -Property Url -Like -Value '*5087' |
                Stop-XmipOperationWeb
    #>
    [CmdletBinding(
        SupportsShouldProcess,
        ConfirmImpact = 'Medium',
        DefaultParameterSetName = 'All')]
    [OutputType([void])]
    param(
        [Parameter(ParameterSetName = 'Object', ValueFromPipeline)]
        [PSTypeName('Xmip.Web')]
        [PSObject[]] $Web,

        [Parameter(ParameterSetName = 'Id', Mandatory)]
        [int[]] $Id
    )

    begin {
        # A list, since the pipeline hands the hosts over one call at a time.
        [List[int]] $targets = [List[int]]::new()
    }

    process {
        foreach ($item in @($Web)) {
            if ($null -ne $item) {
                $targets.Add([int] $item.Id)
            }
        }

        if ($PSBoundParameters.ContainsKey('Id')) {
            $targets.AddRange($Id)
        }
    }

    end {
        # Every stop is audited, and so is every failure (ADR-0062).
        trap {
            Write-XmipAudit -Action 'Stop-XmipOperationWeb' -ErrorRecord $_
            break
        }

        [object[]] $running = @(Get-XmipOperationWeb)

        if ($PSCmdlet.ParameterSetName -eq 'All') {
            $targets.AddRange([int[]] @($running | ForEach-Object -Process { $_.Id }))
        }

        foreach ($number in @($targets | Sort-Object -Unique)) {
            $found = $running | Where-Object { $_.Id -eq $number } | Select-Object -First 1

            if ($null -eq $found) {
                Write-Error -Message (
                    "No Xmip web monitor has pid $number. Get-XmipOperationWeb lists them.")
                continue
            }

            if ($PSCmdlet.ShouldProcess("web monitor at $($found.Url) (pid $number)", 'Stop')) {
                Stop-XmipProcess -Id $number -ErrorAction SilentlyContinue
                Write-XmipAudit -Action 'Stop-XmipOperationWeb' -Phase Finished -Property @{
                    Id  = $number
                    Url = $found.Url
                }
                Write-Verbose -Message "stopped web monitor $number"
            }
        }
    }
}
