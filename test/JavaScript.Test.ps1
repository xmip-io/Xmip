#requires -PSEdition Core

<#
    The estate holds no hand-written JavaScript. TypeScript lives in the VS
    Code extension's shell and nowhere else (the owner, 2026-09-10: *keep
    TypeScript and JavaScript only to the VS Code extension*), and there it
    is TypeScript too (the owner, 2026-10-22: *But not JavaScript.*; ADR-0014,
    amendment 2026-10-22): what runs as JavaScript is the compiler's output,
    build output that is never tracked. The extension's ESLint configuration
    was the last .mjs; ESLint itself went on 2026-11-03.

    Nor does anything else use Node.js or npm (the owner, 2026-12-05: *We do
    not want JavaScript, node.js or npm anywhere else*): TypeScript and its
    package manifests sit in the extension alone, and no script, workflow or
    program the estate tracks starts node, npm or npx or runs JavaScript in
    another program's Node.js. The extension itself is built without either
    (Build-XmipExtension). Rust is the runtime's language and .NET, PowerShell
    among it, the operations' (the owner, the same day: *Rust for runtime,
    .NET for operations*). The overview's media tooling was JavaScript on
    Node.js until that day and is PowerShell now.

    Every repository of the estate is asked what it tracks, the root and each
    submodule, so a file committed anywhere fails here.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
}

Describe 'JavaScript' {
    It 'is tracked nowhere in the estate' {
        [string[]] $tracked = @(
            git -C $script:Root ls-files --recurse-submodules -- '*.js' '*.mjs' '*.cjs'
        )

        $LASTEXITCODE | Should-Be 0 -Because 'git lists what every repository tracks'
        $tracked | Should-BeCollection -Count 0 -Because (
            'the estate holds no hand-written JavaScript; write it in TypeScript in the ' +
            "VS Code extension, or in the language its module is written in:`n" +
            ($tracked -join "`n"))
    }

    It 'keeps TypeScript and its package manifests inside the VS Code extension' {
        [string] $extension = 'module/core/operation/gui/vscode/extension/'
        [string[]] $patterns = @(
            '*.ts', '*.tsx', '*.jsx', '*package.json', '*package-lock.json', '*.npmrc',
            '*tsconfig*.json')
        [string[]] $tracked = @(git -C $script:Root ls-files --recurse-submodules -- $patterns)

        $LASTEXITCODE | Should-Be 0 -Because 'git lists what every repository tracks'
        [string[]] $outside = @($tracked | Where-Object { -not $_.StartsWith($extension) })
        $outside | Should-BeCollection -Count 0 -Because (
            "TypeScript and npm's manifests belong to the VS Code extension alone:`n" +
            ($outside -join "`n"))
    }

    It 'is started by no script, workflow or program the estate tracks' {
        # A command that starts Node.js, npm or npx, or borrows a program's
        # own Node.js; the word node alone is Xmip's own noun, and Rust's &&
        # is no call operator. The extension's own workflow is the
        # extension's: it compiles and tests the shell, and raises its lock,
        # on GitHub alone.
        [string] $starts = (
            '(^|[^&])&[ \t]*[''"]?(node|npm|npx)(\.exe|\.cmd)?[''"]?([ \t]|$)' +
            '|Start-Process[^&]*-FilePath[ \t]*[''"]?(node|npm|npx)' +
            '|\b(npm|npx)[ \t]+(install|ci|run|exec|pack)\b|ELECTRON_RUN_AS_NODE')
        [string[]] $paths = @(
            '*.ps1', '*.psm1', '*.yml', '*.yaml', '*.cs', '*.rs', '*.toml',
            ':!test/JavaScript.Test.ps1',
            ':!module/core/operation/gui/vscode/.github/workflows/verify.yml')
        [string[]] $found = @(
            git -C $script:Root grep --recurse-submodules -n -I -E $starts -- $paths)

        @(0, 1) | Should-ContainCollection $LASTEXITCODE -Because (
            'git grep answers found (0) or none (1)')
        $found | Should-BeCollection -Count 0 -Because (
            "the estate runs no Node.js and no npm; Rust for the runtime, .NET for operations:`n" +
            ($found -join "`n"))
    }
}
