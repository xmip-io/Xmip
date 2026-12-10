#requires -PSEdition Core

<#
    The module ran git five ways until 2026-09-23, and the written-out calls
    checked the exit code where someone remembered to. Publish-XmipPin did not
    after a commit, so a failed commit followed by an empty push reported the
    estate pinned (open-problems.md, problem 25, row l). These hold the one
    way to its promise, and hold every other file to the one way.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Repository = Join-Path -Path $TestDrive -ChildPath 'repository'
    $null = New-Item -ItemType Directory -Path $script:Repository

    & (Get-Module -Name Xmip) {
        param($At)

        $null = Invoke-XmipGit -At $At -Arguments @('init', '--quiet')
    } $script:Repository
}

Describe 'Invoke-XmipGit' {
    It 'returns what git wrote to standard output' {
        $said = & (Get-Module -Name Xmip) {
            param($At)

            Invoke-XmipGit -At $At -Arguments @('rev-parse', '--is-inside-work-tree')
        } $script:Repository

        $said | Should-Be 'true'
    }

    It 'throws on a failure, naming the command and where it ran' {
        {
            & (Get-Module -Name Xmip) {
                param($At)

                Invoke-XmipGit -At $At -Arguments @('rev-parse', '--verify', 'no-such-ref')
            } $script:Repository
        } | Should-Throw -ExceptionMessage '*git rev-parse --verify no-such-ref in*failed*'
    }

    It 'answers a question with -Test and throws nothing' {
        $answers = & (Get-Module -Name Xmip) {
            param($At)

            Invoke-XmipGit -At $At -Arguments @('rev-parse', '--verify', 'no-such-ref') -Test
            Invoke-XmipGit -At $At -Arguments @('rev-parse', '--is-inside-work-tree') -Test
        } $script:Repository

        $answers | Should-BeCollection @($false, $true)
    }

    It 'hands git its standard input, and takes an exit code that is an answer' {
        # check-ignore says 1 where nothing given is ignored (2026-11-24, the
        # send to a test computer, Get-XmipEstateSent).
        Set-Content -LiteralPath (
            Join-Path -Path $script:Repository -ChildPath '.gitignore') -Value '*.log'

        $said = & (Get-Module -Name Xmip) {
            param($At)

            # PowerShell ends what it hands git with this system's line end.
            [hashtable] $ask = @{ At = $At; Arguments = @('check-ignore', '--stdin') }
            Invoke-XmipGit @ask -Given "a.log`nb.txt" -Answer 0, 1
            Invoke-XmipGit @ask -Given 'b.txt' -Answer 0, 1
            # Should-Throw returns the error it caught; this block's output is the answer.
            $null =
            { Invoke-XmipGit @ask -Given 'b.txt' } | Should-Throw -ExceptionMessage '*failed*'
        } $script:Repository

        $said | Should-BeCollection @('a.log')
    }

    It 'is the only place the module runs git' {
        [string] $module = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string[]] $callers = @(
            Get-ChildItem -Path $module -Recurse -Include '*.ps1', '*.psm1' |
                Where-Object -Property Name -NE -Value 'Invoke-XmipGit.ps1' |
                ForEach-Object {
                    [string] $file = $_.Name
                    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
                        $_.FullName, [ref] $null, [ref] $null)

                    $ast.FindAll({
                            param($node)

                            $node -is [System.Management.Automation.Language.CommandAst] -and
                            $node.GetCommandName() -eq 'git'
                        }, $true) |
                        ForEach-Object { "${file}:$($_.Extent.StartLineNumber)" }
                    }
        )

        $callers | Should-BeCollection -Count 0 -Because 'git runs through Invoke-XmipGit'
    }
}

Describe 'What git says of a repository, read once' {
    BeforeAll {
        # An origin of its own, bare, in this run's drive: nothing here ever
        # reaches a real remote.
        [string] $script:Origin = Join-Path -Path $TestDrive -ChildPath 'origin.git'
        [string] $script:Clone = Join-Path -Path $TestDrive -ChildPath 'clone'

        & (Get-Module -Name Xmip) {
            param($Origin, $Clone)

            $null = Invoke-XmipGit -Arguments @('init', '--bare', '--quiet', '-b', 'main', $Origin)
            $null = Invoke-XmipGit -Arguments @('clone', '--quiet', $Origin, $Clone) 2>$null

            foreach ($setting in @(
                    @('config', 'user.name', 'Xmip test'),
                    @('config', 'user.email', 'test@example.invalid'),
                    @('checkout', '--quiet', '-b', 'main'),
                    @('config', 'branch.main.remote', 'origin'),
                    @('config', 'branch.main.merge', 'refs/heads/main'))) {
                $null = Invoke-XmipGit -At $Clone -Arguments $setting
            }
        } $script:Origin $script:Clone
    }

    It 'commits and pushes what is staged, and does nothing when nothing is' {
        Set-Content -LiteralPath (
            Join-Path -Path $script:Clone -ChildPath 'first.txt') -Value 'first'

        $landed = & (Get-Module -Name Xmip) {
            param($At)

            @(Submit-XmipRepositoryChange -At $At -Message 'First' 6>$null)
            @(Submit-XmipRepositoryChange -At $At -Message 'Nothing' 6>$null).Count
        } $script:Clone

        $landed[0].Path | Should-Be 'first.txt'
        $landed[0].Gitlink | Should-BeFalse
        $landed[-1] | Should-Be 0

        & (Get-Module -Name Xmip) {
            param($Origin)

            Invoke-XmipGit -At $Origin -Arguments @('log', '-1', '--format=%s', 'main')
        } $script:Origin | Should-Be 'First'
    }

    It 'reads the branch, its upstream, how far ahead and every changed path' {
        Set-Content -LiteralPath (
            Join-Path -Path $script:Clone -ChildPath 'first.txt') -Value 'changed'
        Set-Content -LiteralPath (
            Join-Path -Path $script:Clone -ChildPath 'new file.txt') -Value 'new'

        $status = & (Get-Module -Name Xmip) {
            param($At)

            $null = Invoke-XmipGit -At $At -Arguments @('commit', '--quiet', '-am', 'Ahead')
            Set-Content -LiteralPath (Join-Path -Path $At -ChildPath 'first.txt') -Value 'again'
            Get-XmipRepositoryStatus -At $At
        } $script:Clone

        $status.Branch | Should-Be 'main'
        $status.Detached | Should-BeFalse
        $status.HasUpstream | Should-BeTrue
        $status.AheadBy | Should-Be 1
        $status.BehindBy | Should-Be 0
        $status.Changed | Should-Be 1
        $status.Untracked | Should-Be 1
        @($status.Entry | ForEach-Object { "$($_.State)|$($_.Path)" }) |
            Should-BeCollection @(' M|first.txt', '??|new file.txt')
    }

    It 'counts a detached HEAD''s commits against origin''s main' {
        # 2026-10-28, at root 2cee9d4: a module clones detached, git gives no
        # ahead count for a detached HEAD, and test/core/system-test' pinned
        # commit read as 0 ahead, so Publish-XmipUnpushed never pushed it.
        $status = & (Get-Module -Name Xmip) {
            param($At)

            $null = Invoke-XmipGit -At $At -Arguments @('checkout', '--quiet', '-f', 'main')
            $null = Invoke-XmipGit -At $At -Arguments @('push', '--quiet', 'origin', 'main')
            $null = Invoke-XmipGit -At $At -Arguments @('checkout', '--quiet', '--detach')
            Set-Content -LiteralPath (Join-Path -Path $At -ChildPath 'first.txt') -Value 'pinned'
            $null = Invoke-XmipGit -At $At -Arguments @('commit', '--quiet', '-am', 'Pinned')
            Get-XmipRepositoryStatus -At $At
        } $script:Clone

        $status.Detached | Should-BeTrue
        $status.HasUpstream | Should-BeFalse
        $status.AheadBy | Should-Be 1
        $status.BehindBy | Should-Be 0
    }
}

Describe 'What a working tree mounts, read once' {
    It 'reads .gitmodules through git, nested submodules joined to their parent' {
        [string] $tree = Join-Path -Path $TestDrive -ChildPath 'mounts'
        $null = New-Item -ItemType Directory -Path (
            Join-Path -Path $tree -ChildPath 'module/core/transport') -Force

        Set-Content -LiteralPath (Join-Path -Path $tree -ChildPath '.gitmodules') -Value @(
            '[submodule "modules/transport"]'
            '    path = module/core/transport'
            '    url = https://github.com/example/xmip-core-transport.git'
        )
        Set-Content -LiteralPath (
            Join-Path -Path $tree -ChildPath 'module/core/transport/.gitmodules') -Value @(
            '[submodule "file"]'
            '    path = file'
            '    url = https://github.com/example/xmip-core-transport-file'
        )

        $mounted = & (Get-Module -Name Xmip) {
            param($Root)

            @(Get-XmipSubmodule -Root $Root -Recurse)
        } $tree

        @($mounted.Path) |
            Should-BeCollection @('module/core/transport', 'module/core/transport/file')
        @($mounted.Repository) |
            Should-BeCollection @('xmip-core-transport', 'xmip-core-transport-file')
        $mounted[0].Name | Should-Be 'modules/transport'
    }
}
