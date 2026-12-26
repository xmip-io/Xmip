function Add-XmipDeployGuest {
    <#
        .SYNOPSIS
            Give Ansible the guest DSC documents shared with Microsoft DSC.
            Only the controller slices and signs. No authority key is shipped.

        .PARAMETER Read
            The resolved environment.

        .PARAMETER Children
            Ansible inventory groups.

        .PARAMETER Estate
            The clone containing the DSC resources.

        .PARAMETER Prepare
            Sign the node slices and build the module archives before applying.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Children,

        [Parameter(Mandatory)]
        [string] $Estate,

        [Parameter()]
        [switch] $Prepare
    )

    [string] $folder = Join-Path -Path $Estate -ChildPath 'deploy/dsc/msdsc/environment'
    $machine = Read-XmipYaml -Path (Join-Path -Path $folder -ChildPath 'machine.dsc.yaml')
    $external = Read-XmipYaml -Path (Join-Path -Path $folder -ChildPath 'far-end.dsc.yaml')
    $Children['xmip_far_ends'] = @{ hosts = [ordered] @{} }
    [string] $names = @($Read.Nodes | ForEach-Object {
            "$($_.machine.address) $($_.node)" }) -join "`n"
    if ($Prepare -and $Read.Nodes.Count) {
        . (Join-Path -Path $folder -ChildPath 'Program.ps1')
        . (Join-Path -Path $folder -ChildPath 'EnvironmentSlice.ps1')
        New-XmipDeployModuleArchive -Packages $Read.Node.packages
    }

    foreach ($item in @($Read.FarEnds) + @($Read.Nodes)) {
        [bool] $node = $item.ContainsKey('node')
        [string] $name = $node ? $item.node : $item.name
        [string] $family = $item.machine.family
        [string] $identity = $node ? $Read.Node.identity : $Read.Identity
        [hashtable] $files = @{}
        foreach ($leaf in 'node.pem', 'node.key', 'anchors.pem') {
            $files[$leaf] = Join-Path -Path $identity -ChildPath $name, $leaf
        }
        if ($node) {
            $target = $Children.xmip_nodes.hosts[$item.machine.name]
            $package = $Read.Node.packages[$family]
            $account = $machine.parameters.accounts.defaultValue[$family]
            [string] $into = Join-Path -Path $Read.Node.slices -ChildPath $name
            if ($Prepare) {
                Set-EnvironmentSlice -Instance @{
                    program = $Read.Node.slicer; configuration = $Read.File
                    cluster = $Read.Cluster; authority = $Read.Node.authority
                    bind = $Read.Bind; listen = $Read.Listen; nodes = $Read.Placed
                    node = $name; into = $into
                } -Confirm:$false
            }
            $files['node.xmip'] = Join-Path -Path $into -ChildPath 'node.xmip'
            $files['authority.pem'] = Join-Path -Path $into -ChildPath 'authority/authority.pem'
            $files['openings'] = Join-Path -Path $into -ChildPath 'openings'
            $files['approved.toml'] = Join-Path -Path $Read.Node.membership -ChildPath (
                'approved.toml')
            $files['directory.toml'] = Join-Path -Path $Read.Node.membership -ChildPath (
                $family, 'directory.toml')
            $files[$package.file] = $package.path
            $files['modules.zip'] = $package.archive
            $parameters = @{
                family = $family; node = $name; cluster = $Read.Cluster
                account = $account.ofNode ? "$($account.name)$name" : $account.name
                package = $package.file; names = $names
                layout  = $machine.parameters.layout.defaultValue[$family]
                proxy   = $Read.ProxySetting[$name]
            }
        }
        else {
            $target = @{}
            $Children.xmip_far_ends.hosts[$item.machine.name] = $target
            $program = $Read.Programs[$family]
            $files[$program.file] = $program.path
            $parameters = @{
                name = $name; program = $program.file
                layout = $external.parameters.layout.defaultValue[$family]
            }
        }
        $target.xmip_dsc = @{
            document = $node ? 'node.dsc.yaml' : 'far-end-program.dsc.yaml'
            template = $folder; files = $files; parameters = $parameters
        }
    }
}
