#requires -PSEdition Core

<#
    The landing verified one tree and committed another (the estate code
    review, 2026-12-06; ADR-0060 and ADR-0016, amendments 2026-12-06). These
    hold each rule it keeps now, on an estate of git repositories in this
    run's drive, every origin a bare repository beside it, so nothing here
    reaches a real remote:

      What is committed is what was verified.
      Only main is ever pushed.
      A pin moves a gitlink only forward, unless -Rewind names the module.
      Nothing is pinned that is not pushed.
      -Pin stages gitlinks alone.
      A declared module whose folder is missing is refused.
      A local main holding unpushed commits is never reset.
      A refusal after verification fails the run.
      What it says it pinned is every gitlink it pinned.

    The estate: the root mounts module/a and module/c, and module/c mounts
    its technology t, as the estate's capabilities do. What verifies is
    mocked, Test-XmipChangeTree, and so is what regenerates documents;
    everything git does is real.
#>

BeforeAll {
    $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'

    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # git's settings for this run alone, given back after: a local path is a
    # submodule's URL here, which git refuses by default since 2.38.
    [hashtable] $script:GitSetting = @{
        GIT_CONFIG_COUNT   = '5'
        GIT_CONFIG_KEY_0   = 'protocol.file.allow'
        GIT_CONFIG_VALUE_0 = 'always'
        GIT_CONFIG_KEY_1   = 'user.name'
        GIT_CONFIG_VALUE_1 = 'Xmip test'
        GIT_CONFIG_KEY_2   = 'user.email'
        GIT_CONFIG_VALUE_2 = 'test@example.invalid'
        GIT_CONFIG_KEY_3   = 'init.defaultBranch'
        GIT_CONFIG_VALUE_3 = 'main'
        GIT_CONFIG_KEY_4   = 'advice.detachedHead'
        GIT_CONFIG_VALUE_4 = 'false'
    }
    [hashtable] $script:GitBefore = @{}

    foreach ($name in $script:GitSetting.Keys) {
        $script:GitBefore[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $script:GitSetting[$name])
    }

    <#
        .SYNOPSIS
        Runs git for the fixture, returns what it wrote, and throws when it
        fails.
    #>
    function Invoke-XmipFixtureGit {
        param(
            [Parameter(Mandatory)]
            [string] $At,

            [Parameter(Mandatory)]
            [string[]] $Arguments
        )

        [object[]] $said = @(& git -C $At @Arguments 2>&1)

        if ($LASTEXITCODE -ne 0) {
            throw [System.InvalidOperationException]::new(
                "git $($Arguments -join ' ') in $At failed: $($said -join ' ')")
        }

        return @(
            $said |
                Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] } |
                ForEach-Object { [string] $_ }
        )
    }

    <#
        .SYNOPSIS
        One commit in a working tree: a file written, everything staged.
    #>
    function New-XmipFixtureCommit {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'A fixture that commits in this run''s drive; -WhatIf has no use here')]
        param(
            [Parameter(Mandatory)]
            [string] $At,

            [Parameter(Mandatory)]
            [string] $File,

            [Parameter(Mandatory)]
            [string] $Text
        )

        [string] $path = Join-Path -Path $At -ChildPath $File
        $null = New-Item -ItemType Directory -Path (Split-Path -Path $path -Parent) -Force
        Set-Content -LiteralPath $path -Value $Text
        $null = Invoke-XmipFixtureGit -At $At -Arguments @('add', '-A')
        $null = Invoke-XmipFixtureGit -At $At -Arguments @('commit', '-q', '-m', $Text)
    }

    <#
        .SYNOPSIS
        An estate in this run's drive: origins under remote/, the estate
        cloned recursively from them under estate/. Returns the folder.
    #>
    function New-XmipLandingEstate {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'A fixture estate in this run''s drive; -WhatIf has no use here')]
        param(
            [Parameter(Mandatory)]
            [string] $Name
        )

        [string] $folder = Join-Path -Path $TestDrive -ChildPath $Name
        [string] $remote = Join-Path -Path $folder -ChildPath 'remote'
        [string] $seed = Join-Path -Path $folder -ChildPath 'seed'
        $null = New-Item -ItemType Directory -Path $remote, $seed -Force

        foreach ($repository in 't', 'c', 'a', 'root') {
            [string] $bare = Join-Path -Path $remote -ChildPath "$repository.git"
            $null = Invoke-XmipFixtureGit -At $folder -Arguments @('init', '-q', '--bare', $bare)
            $null = Invoke-XmipFixtureGit -At $seed -Arguments @('clone', '-q', $bare, $repository)
        }

        # Each origin exists before what mounts it.
        [System.Collections.Specialized.OrderedDictionary] $mounts = [ordered] @{
            t    = @()
            c    = @(, @('t', 't'))
            a    = @()
            root = @(@('a', 'module/a'), @('c', 'module/c'))
        }

        foreach ($repository in $mounts.Keys) {
            [string] $at = Join-Path -Path $seed -ChildPath $repository
            Set-Content -LiteralPath (Join-Path -Path $at -ChildPath 'README.md') -Value $repository

            foreach ($mount in $mounts[$repository]) {
                [string] $url = Join-Path -Path $remote -ChildPath "$($mount[0]).git"
                [string[]] $add = @('submodule', 'add', '-q', $url, $mount[1])
                $null = Invoke-XmipFixtureGit -At $at -Arguments $add
            }

            New-XmipFixtureCommit -At $at -File 'src/lib.rs' -Text "$repository one"
            $null = Invoke-XmipFixtureGit -At $at -Arguments @('push', '-q', 'origin', 'main')
        }

        [string] $bareRoot = Join-Path -Path $remote -ChildPath 'root.git'
        [string[]] $clone = @('clone', '-q', '--recursive', $bareRoot, 'estate')
        $null = Invoke-XmipFixtureGit -At $folder -Arguments $clone

        return $folder
    }

    <#
        .SYNOPSIS
        The commit origin's main is, in one of the fixture's bare
        repositories.
    #>
    function Get-XmipFixtureOrigin {
        param(
            [Parameter(Mandatory)]
            [string] $Folder,

            [Parameter(Mandatory)]
            [string] $Repository
        )

        [string] $bare = Join-Path -Path $Folder -ChildPath "remote/$Repository.git"

        return (Invoke-XmipFixtureGit -At $bare -Arguments @('rev-parse', 'main'))[0]
    }

    <#
        .SYNOPSIS
        A second clone of the estate, elsewhere, as another machine would
        hold it.
    #>
    function New-XmipFixtureElsewhere {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'A fixture that clones in this run''s drive; -WhatIf has no use here')]
        param(
            [Parameter(Mandatory)]
            [string] $Folder
        )

        [string] $bareRoot = Join-Path -Path $Folder -ChildPath 'remote/root.git'
        [string[]] $clone = @('clone', '-q', '--recursive', $bareRoot, 'elsewhere')
        $null = Invoke-XmipFixtureGit -At $Folder -Arguments $clone

        return Join-Path -Path $Folder -ChildPath 'elsewhere'
    }

    # What verifies, what regenerates documents and what audits are the
    # landing's other business, and their own tests'. Test-XmipChangeTree
    # verifies what it is given unless an It says otherwise.
    Mock -ModuleName Xmip Write-XmipAudit { }
    Mock -ModuleName Xmip Update-XmipGeneratedDocument { }
    Mock -ModuleName Xmip Test-XmipCodeChange { $true }
    Mock -ModuleName Xmip Get-XmipModuleConsumer { }
    Mock -ModuleName Xmip Get-XmipModuleOrder { $Module }
    Mock -ModuleName Xmip Test-XmipChangeTree {
        [pscustomobject] @{ Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @() }
    }
}

AfterAll {
    foreach ($name in $script:GitBefore.Keys) {
        [Environment]::SetEnvironmentVariable($name, $script:GitBefore[$name])
    }

    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe 'What is committed is what was verified' {
    It 'lands a change as it was verified, and the root commits its gitlink alone' {
        [string] $folder = New-XmipLandingEstate -Name 'lands'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Set-Content -LiteralPath "$estate/module/a/src/lib.rs" -Value 'a two'

        $null = Publish-XmipChange -RepositoryRoot $estate -Message 'Two' 6>$null

        [string] $landed = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        [string] $bareA = Join-Path -Path $folder -ChildPath 'remote/a.git'
        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        Invoke-XmipFixtureGit -At $bareA -Arguments @('show', 'main:src/lib.rs') |
            Should-Be 'a two'
        (Invoke-XmipFixtureGit -At $bareRoot -Arguments @('ls-tree', 'main', 'module/a')) |
            Should-MatchString $landed
        Invoke-XmipFixtureGit -At $bareRoot -Arguments @('diff', '--name-only', 'main~1', 'main') |
            Should-BeCollection @('module/a')
    }

    It 'refuses a file written while the tree verified, naming it, and pushes nothing' {
        [string] $folder = New-XmipLandingEstate -Name 'written'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Set-Content -LiteralPath "$estate/module/a/src/lib.rs" -Value 'a two'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'
        Mock -ModuleName Xmip Test-XmipChangeTree {
            [string] $late = Join-Path -Path $RepositoryRoot -ChildPath 'module/a/src/late.rs'
            Set-Content -LiteralPath $late -Value 'x'
            [pscustomobject] @{ Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @() }
        }
        [string] $said = '*Changed while the landing verified*module/a: src/late.rs*'

        { Publish-XmipChange -RepositoryRoot $estate -Message 'Two' 6>$null } |
            Should-Throw -ExceptionMessage $said

        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }

    It 'refuses build output the verification left, as it refuses it before' {
        [string] $folder = New-XmipLandingEstate -Name 'built'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Set-Content -LiteralPath "$estate/module/a/src/lib.rs" -Value 'a two'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        Mock -ModuleName Xmip Test-XmipChangeTree {
            [string] $dll = Join-Path -Path $RepositoryRoot -ChildPath (
                'module/a/src/X/bin/Debug/x.dll')
            $null = New-Item -ItemType File -Path $dll -Force
            [pscustomobject] @{ Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @() }
        }
        [string] $said = '*Verified, and these would now commit build output*src/X/bin/Debug/x.dll*'

        { Publish-XmipChange -RepositoryRoot $estate -Message 'Two' 6>$null } |
            Should-Throw -ExceptionMessage $said

        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
    }

    It 'refuses, at the commit, a file changed since the landing read it' {
        [string] $folder = New-XmipLandingEstate -Name 'committing'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Set-Content -LiteralPath "$estate/module/a/src/lib.rs" -Value 'a two'

        InModuleScope Xmip -Parameters @{ Estate = $estate } {
            param([string] $Estate)

            [hashtable] $state = Get-XmipEstateState -RepositoryRoot $Estate
            [string] $at = Join-Path -Path $Estate -ChildPath 'module/a'
            Set-Content -LiteralPath "$at/src/lib.rs" -Value 'a three'
            [hashtable] $commit = @{
                At = $at; Message = 'Three'; Stage = 'Files'; Verified = $state
            }

            { Submit-XmipRepositoryChange @commit 6>$null } |
                Should-Throw -ExceptionMessage '*not as it was verified*src/lib.rs*'
            @(git -C $at log --format=%s) | Should-BeCollection @('a one')
        }
    }
}

Describe 'Only main is ever pushed' {
    It 'refuses a clean module on a branch of its own before verifying, and pushes nothing' {
        [string] $folder = New-XmipLandingEstate -Name 'side'
        [string] $at = Join-Path -Path $folder -ChildPath 'estate/module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-b', 'side')
        New-XmipFixtureCommit -At $at -File 'src/side.rs' -Text 'side'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'

        [string] $estate = Split-Path -Path (Split-Path -Path $at -Parent) -Parent
        { Publish-XmipChange -RepositoryRoot $estate 6>$null } |
            Should-Throw -ExceptionMessage '*module*a is on the branch side*'

        Should-NotInvoke -ModuleName Xmip Test-XmipChangeTree
        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
    }

    It 'refuses commits origin lacks on a detached head that is not main' {
        [string] $folder = New-XmipLandingEstate -Name 'detached'
        [string] $at = Join-Path -Path $folder -ChildPath 'estate/module/a'
        New-XmipFixtureCommit -At $at -File 'src/loose.rs' -Text 'loose'

        [string] $estate = Split-Path -Path (Split-Path -Path $at -Parent) -Parent
        { Publish-XmipChange -RepositoryRoot $estate 6>$null } |
            Should-Throw -ExceptionMessage '*holds commits not on origin on a detached head*'

        Should-NotInvoke -ModuleName Xmip Test-XmipChangeTree
    }

    It 'verifies a clean module ahead of origin on main, then pushes and pins it' {
        [string] $folder = New-XmipLandingEstate -Name 'ahead'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-B', 'main')
        New-XmipFixtureCommit -At $at -File 'src/ahead.rs' -Text 'ahead'
        [string] $head = (Invoke-XmipFixtureGit -At $at -Arguments @('rev-parse', 'HEAD'))[0]

        $null = Publish-XmipChange -RepositoryRoot $estate -Message 'Ahead' 6>$null

        Should-Invoke -ModuleName Xmip Test-XmipChangeTree -Times 1 -Exactly -ParameterFilter {
            $Ordered -contains 'module/a'
        }
        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $head
        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        (Invoke-XmipFixtureGit -At $bareRoot -Arguments @('ls-tree', 'main', 'module/a')) |
            Should-MatchString $head
    }

    It 'refuses a skipped dirty parent before pinning nested modules' {
        [string] $folder = New-XmipLandingEstate -Name 'skippedparent'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'c'
        Set-Content -LiteralPath "$estate/module/c/src/lib.rs" -Value 'not verified'
        Mock -ModuleName Xmip Test-XmipChangeTree {
            [pscustomobject] @{ Verified = @(); Skipped = @($Ordered); Failed = ''; Failure = @() }
        }

        { Publish-XmipChange -RepositoryRoot $estate -Message 'Skipped' 6>$null } |
            Should-Throw -ExceptionMessage '*skipped parent*module/c*'

        Get-XmipFixtureOrigin -Folder $folder -Repository 'c' | Should-Be $before
    }

    It 'pushes and pins no commit that did not verify here' {
        [string] $folder = New-XmipLandingEstate -Name 'skipped'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-B', 'main')
        New-XmipFixtureCommit -At $at -File 'src/ahead.rs' -Text 'ahead'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        Mock -ModuleName Xmip Test-XmipChangeTree {
            [pscustomobject] @{ Verified = @(); Skipped = @($Ordered); Failed = ''; Failure = @() }
        }

        { Publish-XmipChange -RepositoryRoot $estate -Message 'Ahead' 6>$null } |
            Should-Throw -ExceptionMessage '*pinned at commits their origin lacks*module/a*'

        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
    }

    It 'never puts main at a detached head over commits main alone holds' {
        [string] $folder = New-XmipLandingEstate -Name 'kept'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', 'main')
        New-XmipFixtureCommit -At $at -File 'src/mine.rs' -Text 'mine'
        [string] $mine = (Invoke-XmipFixtureGit -At $at -Arguments @('rev-parse', 'main'))[0]
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '--detach', 'HEAD~1')
        Set-Content -LiteralPath "$at/src/lib.rs" -Value 'a two'

        { Publish-XmipChange -RepositoryRoot $estate -Message 'Two' 6>$null } |
            Should-Throw -ExceptionMessage '*holds 1 commit(s) neither at the head nor on origin*'

        (Invoke-XmipFixtureGit -At $at -Arguments @('rev-parse', 'main'))[0] | Should-Be $mine
        Should-NotInvoke -ModuleName Xmip Test-XmipChangeTree
    }

    It 'pushes nothing but main' {
        [string] $folder = New-XmipLandingEstate -Name 'pushing'
        [string] $at = Join-Path -Path $folder -ChildPath 'estate/module/a'

        InModuleScope Xmip -Parameters @{ At = $at } {
            # $At is a -Parameters entry, which Pester makes this block's variable.
            { Push-XmipMain -At $At } |
                Should-Throw -ExceptionMessage '*on a detached head, and only main is pushed*'
        }
    }
}

Describe 'A pin moves only forward, to a commit origin has' {
    BeforeAll {
        <#
            .SYNOPSIS
            Another machine lands module/a and pins it; this estate pulls the
            root and not its modules, so module/a stands where it was.
        #>
        function Initialize-XmipFixturePull {
            param(
                [Parameter(Mandatory)]
                [string] $Folder
            )

            [string] $elsewhere = New-XmipFixtureElsewhere -Folder $Folder
            [string] $other = Join-Path -Path $elsewhere -ChildPath 'module/a'
            $null = Invoke-XmipFixtureGit -At $other -Arguments @('checkout', '-q', '-B', 'main')
            New-XmipFixtureCommit -At $other -File 'src/two.rs' -Text 'a two'
            $null = Invoke-XmipFixtureGit -At $other -Arguments @('push', '-q', 'origin', 'main')
            New-XmipFixtureCommit -At $elsewhere -File 'NOTES.md' -Text 'pinned a two'
            [string[]] $push = @('push', '-q', 'origin', 'main')
            $null = Invoke-XmipFixtureGit -At $elsewhere -Arguments $push

            [string] $estate = Join-Path -Path $Folder -ChildPath 'estate'
            $null = Invoke-XmipFixtureGit -At $estate -Arguments @('pull', '-q', '--ff-only')
        }
    }

    It 'refuses to pin a module back to where it stood before the root was pulled' {
        [string] $folder = New-XmipLandingEstate -Name 'back'
        Initialize-XmipFixturePull -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'

        { Publish-XmipChange -RepositoryRoot $estate -Pin 6>$null } |
            Should-Throw -ExceptionMessage '*A pin moves only forward*module/a*'
        { Publish-XmipChange -RepositoryRoot $estate -Message 'Back' 6>$null } |
            Should-Throw -ExceptionMessage '*A pin moves only forward*module/a*'

        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }

    It 'pins it back when -Rewind names it' {
        [string] $folder = New-XmipLandingEstate -Name 'rewound'
        Initialize-XmipFixturePull -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        [string] $head = (Invoke-XmipFixtureGit -At $at -Arguments @('rev-parse', 'HEAD'))[0]

        Publish-XmipChange -RepositoryRoot $estate -Pin -Rewind 'module/a' 6>$null

        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        (Invoke-XmipFixtureGit -At $bareRoot -Arguments @('ls-tree', 'main', 'module/a')) |
            Should-MatchString $head
    }

    It 'refuses a -Rewind that names no declared module' {
        [string] $folder = New-XmipLandingEstate -Name 'unnamed'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'

        { Publish-XmipChange -RepositoryRoot $estate -Pin -Rewind 'module/z' 6>$null } |
            Should-Throw -ExceptionMessage '*-Rewind names module/z*'
    }

    It 'refuses under -Pin a module commit origin lacks, and pushes no module' {
        [string] $folder = New-XmipLandingEstate -Name 'unpushed'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-B', 'main')
        New-XmipFixtureCommit -At $at -File 'src/ahead.rs' -Text 'ahead'
        [string] $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'

        { Publish-XmipChange -RepositoryRoot $estate -Pin 6>$null } |
            Should-Throw -ExceptionMessage '*-Pin moves gitlinks to commits origin has*module/a*'

        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }

    It 'pushes the root with push.recurseSubmodules=check, which refuses an unpushed pin' {
        [string] $folder = New-XmipLandingEstate -Name 'checked'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        [string] $at = Join-Path -Path $estate -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-B', 'main')
        New-XmipFixtureCommit -At $at -File 'src/ahead.rs' -Text 'ahead'
        $null = Invoke-XmipFixtureGit -At $estate -Arguments @('commit', '-q', '-am', 'By hand')
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'

        InModuleScope Xmip -Parameters @{ At = $estate } {
            # $At is a -Parameters entry, which Pester makes this block's variable.
            { Push-XmipMain -At $At } | Should-Throw -ExceptionMessage '*any remote*module/a*'
        }

        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }
}

Describe '-Pin stages gitlinks and nothing else' {
    It 'pins a moved module and its nested one, leaving every other edit uncommitted' {
        [string] $folder = New-XmipLandingEstate -Name 'repair'
        [string] $elsewhere = New-XmipFixtureElsewhere -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'

        foreach ($module in 'module/a', 'module/c/t') {
            [string] $there = Join-Path -Path $elsewhere -ChildPath $module
            $null = Invoke-XmipFixtureGit -At $there -Arguments @('checkout', '-q', '-B', 'main')
            New-XmipFixtureCommit -At $there -File 'src/two.rs' -Text "$module two"
            $null = Invoke-XmipFixtureGit -At $there -Arguments @('push', '-q', 'origin', 'main')

            [string] $here = Join-Path -Path $estate -ChildPath $module
            $null = Invoke-XmipFixtureGit -At $here -Arguments @('fetch', '-q', 'origin')
            [string[]] $forward = @('checkout', '-q', '--detach', 'origin/main')
            $null = Invoke-XmipFixtureGit -At $here -Arguments $forward
        }

        Set-Content -LiteralPath "$estate/README.md" -Value 'half finished'
        Set-Content -LiteralPath "$estate/module/c/src/lib.rs" -Value 'half finished'

        Publish-XmipChange -RepositoryRoot $estate -Pin 6>$null

        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        [string] $bareC = Join-Path -Path $folder -ChildPath 'remote/c.git'
        [string[]] $pinned = @('diff', '--name-only', 'main~1', 'main')
        Invoke-XmipFixtureGit -At $bareRoot -Arguments $pinned |
            Should-BeCollection @('module/a', 'module/c')
        Invoke-XmipFixtureGit -At $bareC -Arguments $pinned | Should-BeCollection @('t')
        Invoke-XmipFixtureGit -At $estate -Arguments @('status', '--short', '--', 'README.md') |
            Should-Be ' M README.md'
        [string] $c = Join-Path -Path $estate -ChildPath 'module/c'
        Invoke-XmipFixtureGit -At $c -Arguments @('status', '--short', '--', 'src/lib.rs') |
            Should-Be ' M src/lib.rs'
        Should-NotInvoke -ModuleName Xmip Update-XmipGeneratedDocument
    }
}

Describe 'What it says it pinned is every gitlink it pinned' {
    # e120873a, 2026-12-08, pinned module/core/library/codec,
    # module/foundation/node, module/platform/runtime and
    # test/core/system-test, and said "3 modules pinned": a pin was counted
    # by its path under module/, and the System Tests mount under test/. A
    # pin is a staged gitlink, wherever its module is mounted.
    BeforeAll {
        <#
            .SYNOPSIS
            Mounts a repository s at test/s in the estate's root, as the
            estate mounts its System Tests, and pushes the root.
        #>
        function Add-XmipFixtureTestMount {
            param(
                [Parameter(Mandatory)]
                [string] $Folder
            )

            [string] $bare = Join-Path -Path $Folder -ChildPath 'remote/s.git'
            [string] $seed = Join-Path -Path $Folder -ChildPath 'seed/s'
            [string] $estate = Join-Path -Path $Folder -ChildPath 'estate'
            $null = Invoke-XmipFixtureGit -At $Folder -Arguments @('init', '-q', '--bare', $bare)
            $null = Invoke-XmipFixtureGit -At $Folder -Arguments @('clone', '-q', $bare, $seed)
            New-XmipFixtureCommit -At $seed -File 'src/lib.rs' -Text 's one'
            $null = Invoke-XmipFixtureGit -At $seed -Arguments @('push', '-q', 'origin', 'main')
            [string[]] $add = @('submodule', 'add', '-q', $bare, 'test/s')
            $null = Invoke-XmipFixtureGit -At $estate -Arguments $add
            $null = Invoke-XmipFixtureGit -At $estate -Arguments @('commit', '-q', '-m', 'Mount s')
            $null = Invoke-XmipFixtureGit -At $estate -Arguments @('push', '-q', 'origin', 'main')
        }
    }

    It 'says, landing, the gitlink mounted outside module/ with the rest' {
        [string] $folder = New-XmipLandingEstate -Name 'counted'
        Add-XmipFixtureTestMount -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Set-Content -LiteralPath "$estate/module/a/src/lib.rs" -Value 'a two'
        Set-Content -LiteralPath "$estate/test/s/src/lib.rs" -Value 's two'
        Set-Content -LiteralPath "$estate/README.md" -Value 'root two'

        [string[]] $said = @(
            Publish-XmipChange -RepositoryRoot $estate -Message 'Two' 6>&1 |
                ForEach-Object { [string] $_ }
        )

        $said | Should-ContainCollection 'OK. Platform repository landed, 2 modules pinned.'
        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        Invoke-XmipFixtureGit -At $bareRoot -Arguments @('diff', '--name-only', 'main~1', 'main') |
            Should-BeCollection @('README.md', 'module/a', 'test/s')
    }

    It 'says it, and counts it in the subject, pinning with no message' {
        [string] $folder = New-XmipLandingEstate -Name 'subject'
        Add-XmipFixtureTestMount -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'

        foreach ($module in 'module/a', 'test/s') {
            [string] $at = Join-Path -Path $estate -ChildPath $module
            $null = Invoke-XmipFixtureGit -At $at -Arguments @('checkout', '-q', '-B', 'main')
            New-XmipFixtureCommit -At $at -File 'src/two.rs' -Text "$module two"
            $null = Invoke-XmipFixtureGit -At $at -Arguments @('push', '-q', 'origin', 'main')
        }

        [string[]] $said = @(
            Publish-XmipPin -RepositoryRoot $estate 6>&1 | ForEach-Object { [string] $_ }
        )

        $said | Should-ContainCollection 'OK. Pinned 2 modules.'
        [string] $bareRoot = Join-Path -Path $folder -ChildPath 'remote/root.git'
        Invoke-XmipFixtureGit -At $bareRoot -Arguments @('log', '-1', '--format=%s', 'main') |
            Should-Be 'Pin 2 modules'
        Invoke-XmipFixtureGit -At $bareRoot -Arguments @('diff', '--name-only', 'main~1', 'main') |
            Should-BeCollection @('module/a', 'test/s')
    }

    It 'reads the pin of a mount that moved by its new path alone' {
        # 2026-12-30: identify/message moved to identity/stream was read as
        # one module of both names, and the landing stopped half way.
        [string] $folder = New-XmipLandingEstate -Name 'moved'
        Add-XmipFixtureTestMount -Folder $folder
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        $null = Invoke-XmipFixtureGit -At $estate -Arguments @('mv', 'test/s', 'test/t')

        [object[]] $staged = @(
            InModuleScope Xmip -Parameters @{ Estate = $estate } {
                Get-XmipStagedGitlink -At $Estate -Path @()
            }
        )

        $staged.Path | Should-Be 'test/t'
    }
}

Describe 'A declared module that is missing is refused' {
    It 'refuses the landing and -Pin alike, naming it, before anything' {
        [string] $folder = New-XmipLandingEstate -Name 'missing'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        Remove-Item -LiteralPath (Join-Path -Path $estate -ChildPath 'module/a') -Recurse -Force
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'

        { Publish-XmipChange -RepositoryRoot $estate -Pin 6>$null } |
            Should-Throw -ExceptionMessage '*missing from the working tree*module/a*'
        { Publish-XmipChange -RepositoryRoot $estate -Message 'Gone' 6>$null } |
            Should-Throw -ExceptionMessage '*missing from the working tree*module/a*'

        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }
}

Describe 'A refusal after verification fails the run' {
    It 'throws over a new module once the tree has verified, and lands nothing' {
        [string] $folder = New-XmipLandingEstate -Name 'new'
        [string] $estate = Join-Path -Path $folder -ChildPath 'estate'
        $null = New-Item -ItemType Directory -Path "$estate/module/n/src" -Force
        Set-Content -LiteralPath "$estate/module/n/Cargo.toml" -Value '[package]'
        Set-Content -LiteralPath "$estate/module/n/src/lib.rs" -Value 'pub fn n() {}'
        Mock -ModuleName Xmip Get-XmipNewModule { 'module/n' }
        [string] $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'
        [string] $said = '*Verified, and nothing landed. No repository yet*module/n*'

        { Publish-XmipChange -RepositoryRoot $estate -Message 'New' 6>$null } |
            Should-Throw -ExceptionMessage $said

        Should-Invoke -ModuleName Xmip Test-XmipChangeTree -Times 1 -Exactly
        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }
}

Describe 'A repository behind origin is refused before anything is verified' {
    It 'refuses a changed module whose origin has moved on' {
        [string] $folder = New-XmipLandingEstate -Name 'behind'
        [string] $elsewhere = New-XmipFixtureElsewhere -Folder $folder
        [string] $other = Join-Path -Path $elsewhere -ChildPath 'module/a'
        $null = Invoke-XmipFixtureGit -At $other -Arguments @('checkout', '-q', '-B', 'main')
        New-XmipFixtureCommit -At $other -File 'src/two.rs' -Text 'a two'
        $null = Invoke-XmipFixtureGit -At $other -Arguments @('push', '-q', 'origin', 'main')

        [string] $at = Join-Path -Path $folder -ChildPath 'estate/module/a'
        $null = Invoke-XmipFixtureGit -At $at -Arguments @('fetch', '-q', 'origin')
        Set-Content -LiteralPath "$at/src/lib.rs" -Value 'a three'

        [string] $estate = Split-Path -Path (Split-Path -Path $at -Parent) -Parent
        { Publish-XmipChange -RepositoryRoot $estate 6>$null } |
            Should-Throw -ExceptionMessage '*Behind origin*module/a, 1 commit(s) behind*'

        Should-NotInvoke -ModuleName Xmip Test-XmipChangeTree
    }
}
Describe 'Hosted crates share one publication' {
    BeforeEach {
        Mock -ModuleName Xmip Get-XmipHostedCrate {
            foreach ($leaf in 'guard', 'second') {
                [pscustomobject]@{ Owner = 'module/a'; Path = "module/a/$leaf"; Peer = $false }
            }
        }
        $folder = New-XmipLandingEstate -Name ([guid]::NewGuid().ToString('N').Substring(0, 6))
        $estate = Join-Path $folder 'estate'
        $null = New-Item -ItemType Directory -Path "$estate/module/a/guard"
        Set-Content -LiteralPath "$estate/module/a/guard/lib.rs" -Value 'changed'
    }

    It 'checks sibling crates and lands a guard under its parent once' {
        Mock -ModuleName Xmip Test-XmipChangeTree {
            if ($Ordered.Count -ne 3 -or 'module/a/guard' -notin $Ordered -or
                'module/a/second' -notin $Ordered -or 'module/a' -notin $Ordered) {
                throw 'Incomplete verification'
            }
            [pscustomobject]@{ Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @() }
        }
        $result = Publish-XmipChange -RepositoryRoot $estate -Message 'Guard' 6>$null
        $result.Landed | Should-BeCollection @('module/a')
        Invoke-XmipFixtureGit -At "$folder/remote/a.git" -Arguments @('show', 'main:guard/lib.rs') |
            Should-Be 'changed'
        $diff = @('diff', '--name-only', 'main~1', 'main')
        Invoke-XmipFixtureGit -At "$folder/remote/root.git" -Arguments $diff |
            Should-BeCollection @('module/a')
    }

    It 'checks peers and publishes once without building an empty group' {
        Mock -ModuleName Xmip Get-XmipHostedCrate {
            foreach ($leaf in 'guard', 'second') {
                [pscustomobject]@{ Owner = 'module/a'; Path = "module/a/$leaf"; Peer = $true }
            }
        }
        Mock -ModuleName Xmip Test-XmipChangeTree {
            if ($Ordered.Count -ne 2 -or 'module/a/guard' -notin $Ordered -or
                'module/a/second' -notin $Ordered) {
                throw 'Expected both peers only'
            }
            [pscustomobject]@{ Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @() }
        }
        $result = Publish-XmipChange -RepositoryRoot $estate -Message 'Peers' 6>$null
        $result.Landed | Should-BeCollection @('module/a')
    }

    It 'refuses a skipped guard before either origin moves' {
        $before = Get-XmipFixtureOrigin -Folder $folder -Repository 'a'
        $root = Get-XmipFixtureOrigin -Folder $folder -Repository 'root'
        Mock -ModuleName Xmip Test-XmipChangeTree {
            [pscustomobject]@{
                Verified = @('module/a', 'module/a/second')
                Skipped  = @('module/a/guard')
                Failed   = ''
                Failure  = @()
            }
        }
        { Publish-XmipChange -RepositoryRoot $estate -Message 'Guard' 6>$null } |
            Should-Throw -ExceptionMessage '*without verifying module/a/guard*'
        Get-XmipFixtureOrigin -Folder $folder -Repository 'a' | Should-Be $before
        Get-XmipFixtureOrigin -Folder $folder -Repository 'root' | Should-Be $root
    }
}
