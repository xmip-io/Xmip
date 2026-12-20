function Select-XmipEnvironmentFile {
    <#
        .SYNOPSIS
            Load an explicit environment or select one in a folder.
        .DESCRIPTION
            Use the runtime's configuration reader. A snapshot or a node slice
            with the same extension is not a cluster. Never choose by filename,
            short name, or enumeration order.
        .PARAMETER Path
            A file or directory. The current directory when omitted.
        .PARAMETER Option
            The command's file parameter, shown when it cannot prompt.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [string] $Path = '.',

        [Parameter(Mandatory)]
        [string] $Option
    )

    $item = Get-Item -LiteralPath $Path -ErrorAction Stop
    if (-not $item.PSIsContainer) {
        if ($item.Extension -ne '.xmip') {
            throw [ArgumentException]::new('Select an .xmip cluster file.')
        }
        return $item.FullName
    }

    $files = @(Get-ChildItem -LiteralPath $item.FullName -File -ErrorAction Stop |
            Where-Object Extension -EQ '.xmip' | Sort-Object Name)
    $choices = @(
        foreach ($file in $files) {
            try {
                $name = Get-XmipClusterName -Path $file.FullName -RequireCluster
                [pscustomobject]@{ File = $file.FullName; Label = "$name ($($file.Name))" }
            }
            catch [System.IO.InvalidDataException] {
                Write-Verbose $_.Exception.Message
            }
        }
    )
    if ($choices.Count -eq 1) { return $choices[0].File }

    $folder = $item.FullName
    $labels = ($choices | ForEach-Object Label) -join ', '
    if (-not (Test-XmipEnvironmentPrompt)) {
        throw [ArgumentException]::new(
            "Found $($choices.Count) environments in $folder. Supply $Option <file>. $labels")
    }

    for ($i = 0; $i -lt $choices.Count; $i++) {
        Write-Information "$($i + 1). $($choices[$i].Label)" -InformationAction Continue
    }
    $prompt = $choices.Count ? 'Select a number or load an .xmip file' : 'Load an .xmip file'
    $answer = ([string] (Read-Host "$prompt (Enter cancels)")).Trim()
    if (-not $answer) { throw [System.OperationCanceledException]::new('No environment selected.') }
    [int] $number = 0
    if ([int]::TryParse($answer, [ref] $number)) {
        if ($number -lt 1 -or $number -gt $choices.Count) {
            throw [ArgumentException]::new("Select a number from 1 to $($choices.Count).")
        }
        return $choices[$number - 1].File
    }
    $file = Get-Item -LiteralPath $answer -ErrorAction Stop
    if ($file.PSIsContainer -or $file.Extension -ne '.xmip') {
        throw [ArgumentException]::new('Select an .xmip cluster file.')
    }
    $null = Get-XmipClusterName -Path $file.FullName -RequireCluster
    return $file.FullName
}

function Test-XmipEnvironmentPrompt {
    <#
        .SYNOPSIS
            Whether the caller can choose an environment at the console.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    return -not [Console]::IsInputRedirected -and
    [Environment]::GetCommandLineArgs() -notcontains '-NonInteractive'
}
