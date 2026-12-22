#requires -Version 7.7.0

<#
.SYNOPSIS
    Prepares the overview's transfer data, collects regenerated narration, or
    validates the story against its voice tracks.

.DESCRIPTION
    The editorial source is story.toml; audio/timing.toml holds each section's
    voice track and its sentence timing. Every mode first refuses a story and a
    timing whose numbers of sections differ, a project source a section
    cites that is not a file of the repository, and unsupported release
    promises. Proposed work belongs in the scene where it matters.

    With no switch, the working area .ai-interaction/presentation is made ready
    to render: build/story.json, the story as JSON transfer data; the host
    images under output/brand-presenters; and for each section whose narration
    its voice track says word for word, the track and its timing as
    build/overview-narration-<n>.wav and .json, n counted from zero. A section
    whose narration changed has its build track removed and is named, so it is
    narrated again; a track is never reused for words it does not say.

    -CollectNarration takes the narration generated into build/, each section's
    track and its timing, refuses one whose words differ from its section or
    whose track is missing, and only then copies the tracks into audio/ as
    scene-<nn>.wav and writes audio/timing.toml.

    -Validate says OK when every section's track says its narration and is
    there, and refuses the first that does not.

    JSON is transfer here; the tracked sources are TOML. TOML is read through
    the estate module's one reader, Read-XmipToml.

.PARAMETER Validate
    Check the story, its sources and its voice tracks; change nothing.

.PARAMETER CollectNarration
    Collect regenerated narration and timing from the working area into
    audio/.

.EXAMPLE
    ./asset/brand/presentation/tools/prepare.ps1 -Validate

.EXAMPLE
    ./asset/brand/presentation/tools/prepare.ps1

.EXAMPLE
    ./asset/brand/presentation/tools/prepare.ps1 -CollectNarration
#>
[CmdletBinding(DefaultParameterSetName = 'Prepare')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Validate')]
    [switch] $Validate,

    [Parameter(Mandatory, ParameterSetName = 'Collect')]
    [switch] $CollectNarration
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

[string] $script:Material = Split-Path -Parent $PSScriptRoot
[string] $script:Root =
(Resolve-Path -LiteralPath (Join-Path -Path $script:Material -ChildPath '../../..')).Path
[string] $script:Work = Join-Path -Path $script:Root -ChildPath '.ai-interaction/presentation'
[System.Text.Encoding] $script:Utf8 = [System.Text.UTF8Encoding]::new($false)
[string] $script:ReleasePromise = '(?i)\b(coming soon|will be released|toward GA)\b'

function Read-PresentationToml {
    # The estate's one TOML reader, in the module's own scope.
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([string] $Path)

    $module = Get-Module -Name Xmip | Select-Object -First 1

    if ($null -eq $module) {
        $module = Import-Module (
            Join-Path -Path $script:Root -ChildPath 'Xmip/Xmip.psd1') -PassThru 3>$null
    }

    return (& $module { param($File) Read-XmipToml -Path $File } $Path)
}

function Get-PresentationStory {
    # The story's sections and the timing's scenes, refused where they do not
    # pair or a cited source is not there.
    [OutputType([pscustomobject])]
    param()

    $story = Read-PresentationToml -Path (Join-Path -Path $script:Material -ChildPath 'story.toml')
    $timing = Read-PresentationToml -Path (
        Join-Path -Path $script:Material -ChildPath 'audio/timing.toml')
    [object[]] $sections = @($story['section'])
    [object[]] $scenes = @($timing['scene'])

    if ($sections.Count -ne $scenes.Count) {
        throw [System.IO.InvalidDataException]::new(
            'REFUSED. Story and audio timing must have the same number of sections.')
    }

    foreach ($section in $sections) {
        foreach ($source in @($section['sources'])) {
            [string] $cited = Join-Path -Path $script:Root -ChildPath $source
            if (-not (Test-Path -LiteralPath $cited -PathType Leaf)) {
                throw [System.IO.FileNotFoundException]::new(
                    "REFUSED. Missing project source: $source", $cited)
            }
        }

        # A proposal may explain the flow without promising a release.
        $fields = 'headline', 'screen', 'narration', 'alt', 'note', 'accessibility_notes'
        foreach ($field in $fields) {
            if ($section.Contains($field) -and
                [string] $section[$field] -match $script:ReleasePromise) {
                throw [System.IO.InvalidDataException]::new(
                    "REFUSED. Release promise in '$($section['title'])' ($field): $($Matches[0]).")
            }
        }
    }

    return [pscustomobject]@{ Sections = $sections; Scenes = $scenes }
}

function Test-PresentationNarration {
    # Whether the captions say the section's narration word for word.
    [OutputType([bool])]
    param($Section, [object[]] $Caption)

    [string] $said = (@($Caption | ForEach-Object { ([string] $_['text']).Trim() })) -join ' '

    return $said -ceq [string] $Section['narration']
}

function ConvertTo-PresentationJson {
    # JSON transfer data, every array kept an array.
    [OutputType([string])]
    param([object[]] $Value)

    return (ConvertTo-Json -InputObject $Value -Depth 32 -Compress)
}

function Initialize-PresentationWork {
    [OutputType([string])]
    param([object[]] $Sections, [object[]] $Scenes)

    [string] $build = Join-Path -Path $script:Work -ChildPath 'build'
    [string] $hosts = Join-Path -Path $script:Work -ChildPath 'output/brand-presenters'
    $null = New-Item -ItemType Directory -Force -Path $build, $hosts
    [System.IO.File]::WriteAllText((Join-Path -Path $build -ChildPath 'story.json'),
        (ConvertTo-PresentationJson -Value $Sections), $script:Utf8)

    [string] $assets = Join-Path -Path $script:Material -ChildPath 'assets'

    foreach ($image in Get-ChildItem -LiteralPath $assets -Filter *.png) {
        Copy-Item -LiteralPath $image.FullName -Destination (
            Join-Path -Path $hosts -ChildPath $image.Name) -Force
    }

    for ([int] $index = 0; $index -lt $Sections.Count; $index++) {
        [string] $prefix = Join-Path -Path $build -ChildPath "overview-narration-$index"
        [object[]] $caption = @($Scenes[$index]['caption'])

        if (-not (Test-PresentationNarration -Section $Sections[$index] -Caption $caption)) {
            [string[]] $stale = "$prefix.wav", "$prefix.json"
            Remove-Item -LiteralPath $stale -Force -ErrorAction Ignore
            "Regenerate narration for section $($index + 1)."
            continue
        }

        [string] $track =
        Join-Path -Path $script:Material -ChildPath "audio/$($Scenes[$index]['file'])"
        Copy-Item -LiteralPath $track -Destination "$prefix.wav" -Force
        [System.IO.File]::WriteAllText("$prefix.json",
            (ConvertTo-PresentationJson -Value $caption), $script:Utf8)
    }

    "Prepared $($Sections.Count) sections in $script:Work."
}

function Get-PresentationCaptionLine {
    # One [[scene.caption]] table as the generated JSON wrote it: each value's
    # own JSON token, which is a TOML value as it stands.
    [OutputType([string])]
    param([System.Text.Json.JsonElement] $Caption)

    '[[scene.caption]]'

    foreach ($property in $Caption.EnumerateObject()) {
        "$($property.Name) = $($property.Value.GetRawText())"
    }

    ''
}

function Save-PresentationNarration {
    [OutputType([string])]
    param([object[]] $Sections)

    [System.Collections.Generic.List[string]] $lines = @(
        '# Generated sentence timing for the checked-in narration.', '')
    [System.Collections.Generic.List[object]] $pending = @()

    for ([int] $index = 0; $index -lt $Sections.Count; $index++) {
        [string] $prefix = Join-Path -Path $script:Work -ChildPath "build/overview-narration-$index"
        [string] $text = [System.IO.File]::ReadAllText("$prefix.json", $script:Utf8)
        [object[]] $caption = @($text | ConvertFrom-Json -AsHashtable)

        if (-not (Test-PresentationNarration -Section $Sections[$index] -Caption $caption)) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED. Regenerated narration differs from section $($index + 1).")
        }

        if (-not (Test-Path -LiteralPath "$prefix.wav" -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new(
                "REFUSED. Missing audio: $prefix.wav", "$prefix.wav")
        }

        [string] $name = 'scene-{0:00}.wav' -f ($index + 1)
        $pending.Add([pscustomobject]@{ From = "$prefix.wav"; To = "audio/$name" })
        $lines.AddRange([string[]] @('[[scene]]', "file = `"$name`"", ''))
        [System.Text.Json.JsonDocument] $document = [System.Text.Json.JsonDocument]::Parse($text)

        try {
            foreach ($element in $document.RootElement.EnumerateArray()) {
                $lines.AddRange([string[]] @(Get-PresentationCaptionLine -Caption $element))
            }
        }
        finally {
            $document.Dispose()
        }
    }

    foreach ($track in $pending) {
        [string] $into = Join-Path -Path $script:Material -ChildPath $track.To
        Copy-Item -LiteralPath $track.From -Destination $into -Force
    }

    [System.IO.File]::WriteAllText((
            Join-Path -Path $script:Material -ChildPath 'audio/timing.toml'),
        ($lines -join "`n"), $script:Utf8)
    'Collected matching narration and timing into the repository.'
}

function Test-PresentationTrack {
    [OutputType([string])]
    param([object[]] $Sections, [object[]] $Scenes)

    for ([int] $index = 0; $index -lt $Sections.Count; $index++) {
        [object[]] $caption = @($Scenes[$index]['caption'])

        if (-not (Test-PresentationNarration -Section $Sections[$index] -Caption $caption)) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED. Audio text differs from section $($index + 1).")
        }

        [string] $track =
        Join-Path -Path $script:Material -ChildPath "audio/$($Scenes[$index]['file'])"

        if (-not (Test-Path -LiteralPath $track -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new(
                "REFUSED. Missing voice track for section $($index + 1).", $track)
        }
    }

    "OK: $($Sections.Count) sections, source references and narration records."
}

$story = Get-PresentationStory

if ($Validate) {
    Test-PresentationTrack -Sections $story.Sections -Scenes $story.Scenes
}
elseif ($CollectNarration) {
    Save-PresentationNarration -Sections $story.Sections
}
else {
    Initialize-PresentationWork -Sections $story.Sections -Scenes $story.Scenes
}
