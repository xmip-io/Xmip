function Get-XmipMediaModule {
    <#
        .SYNOPSIS
            Resolve each declared native library, even when its directory already exists.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        $Content,

        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter(Mandatory)]
        [ValidateSet('Windows', 'Linux')]
        [string] $Family
    )

    $seen = @{}
    foreach ($entry in @(Get-TomlValue -Node $Content -Name 'modules' -Default @())) {
        $name = [string] (Get-TomlValue -Node $entry -Name 'name' -Default '')
        if ($name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]*$') {
            throw [IO.InvalidDataException]::new('Expected a portable native module name.')
        }
        $stem = $name.Replace('-', '_')
        $file = $Family -eq 'Windows' ? "$stem.dll" : "lib$stem.so"
        if ($seen.ContainsKey($file)) {
            throw [IO.InvalidDataException]::new("More than one module resolves to $file.")
        }
        $seen[$file] = $true
        Join-Path -Path $Folder -ChildPath $file
    }
}

function Get-XmipLibraryReadiness {
    <#
        .SYNOPSIS
            Check the actual libraries the selected model will carry.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Context,

        [Parameter(Mandatory)]
        $Content,

        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter(Mandatory)]
        [string] $Family
    )

    try {
        $files = @(Get-XmipMediaModule -Content $Content -Folder $Folder -Family $Family)
        foreach ($file in $files) {
            $item = Get-Item -LiteralPath $file -ErrorAction Ignore
            if (-not $item -or $item.PSIsContainer -or -not $item.Length -or
                ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                Get-XmipReadinessRow -Context $Context -Check Modules -State Blocked -Detail (
                    "Stage $file.")
            }
        }
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check Modules -State Blocked -Detail (
            'Check that declared native module names are portable and distinct.')
    }
}
