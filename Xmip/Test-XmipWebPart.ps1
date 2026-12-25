<#
.SYNOPSIS
    The Web check over a Reference Environment roll: the web operations tool started
    over the roll's monitoring node at its local endpoint, answering over https at its
    address under the System Tests' authority, and an act pressed over that node
    taken.

.DESCRIPTION
    The host is started as the demo starts it, Start-XmipOperationWeb over
    the node of the roll that declares the monitoring role, at its local
    endpoint, with -Tester (ADR-0028, amendment 2026-12-09): a snapshot is
    never acted on, and the demo acts from the Web. So it is built, served
    in Xmip's own TLS under the System Tests' authority and audited as every
    start of it is (ADR-0009, amendment 2026-10-21; ADR-0063). What is
    checked is what a browser on the demo machine meets: the address answers
    https, with a certificate that reaches the anchor the tester's browser
    trusts.

    The check stands where the browser stands, so it reaches the host as a
    browser does, through .NET's own TLS client and not Xmip's: the runtime's
    TLS is the host's side of the connection (xmip_operate.h section 21) and
    no TLS client of it reaches the tooling, and a browser's TLS is never
    Xmip's either — as Xmip.Surface.Test's BrowserOverTlsTest reaches the host.
    The chain is built over the System Tests' anchor alone, with no operating
    system store (ADR-0063), and presents no certificate, which proves no one:
    the host serves such a browser and lets it act on nothing (ADR-0009,
    amendment 2026-10-06). An act is then pressed over the node the host
    follows, through the library it acts through, and must be Taken or
    Asked (Test-XmipRollAct).

    Style: doc/governance/powershell-style.md
#>


# How long a web host just started is given to answer before the check says
# it did not. A start is seconds; how long it took is said either way.
[timespan] $script:XmipWebPartAnswerWait = [timespan]::FromMinutes(1)


function Test-XmipWebPart {
    <#
        .SYNOPSIS
            Starts the web operations tool over the run's monitoring node and
            checks it answers over https under the System Tests' authority and
            an act over that node is taken; returns what it found in words, or
            throws why not.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState: its snapshot and tester, and
            where the host it launched is kept.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run
    )

    $monitoring = Get-XmipRollMonitoringNode -Snapshot $Run['snapshot']
    # Leave an operator's Web session alone. Only this test host uses the
    # loopback port selected by the OS, with the usual test authority.
    [int] $port = Get-XmipFreePort -Count 1
    [hashtable] $asked = @{
        Url         = "https://127.0.0.1:$port"
        Local       = @($monitoring.Endpoint)
        PassThru    = $true
        ErrorAction = 'Stop'
    }

    if ($Run['tester'] -ne '') {
        $asked.Tester = $Run['tester']
    }

    $web = Start-XmipOperationWeb @asked

    if ($null -eq $web) {
        throw [System.InvalidOperationException]::new(
            'Start-XmipOperationWeb started no web host.')
    }

    $Run['launched']['web'] = [int] $web.Id
    Write-XmipReferenceCheckRecord -Run $Run

    [string] $anchor = Get-XmipWebPartAnchor -Id $web.Id
    [string] $answered = Test-XmipWebPartHttps -Url $web.Url -TrustAnchor $anchor
    [string] $acted = Test-XmipRollAct -Node $monitoring
    [string] $for = ($Run['tester'] -ne '') ? "for the tester $($Run['tester'])" :
    'for no tester: a browser acts as no one but the user the host runs as'

    return ("$($web.Url) $answered, its certificate issued under the System Tests' " +
        "authority ($anchor); the host is pid $($web.Id) over $($monitoring.Endpoint), " +
        "$for; $acted")
}


function Get-XmipWebPartAnchor {
    <#
        .SYNOPSIS
            The trust anchor a running web host was given, which must be the
            System Tests' authority's; throws otherwise, or where the host has
            ended.

        .PARAMETER Id
            The host's process id.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [int] $Id
    )

    $layout = Get-XmipSystemTestLayout
    $process = Get-Process -Id $Id -ErrorAction Ignore

    if ($null -eq $process) {
        [string] $logs = (Get-XmipEstateLayout -Root $layout.Root).Web
        throw [System.InvalidOperationException]::new(
            "the web host, pid $Id, ended as it started; its log under $logs says why.")
    }

    [hashtable] $read = @{ CommandLine = "$($process.CommandLine)"; Name = 'Xmip:TrustAnchor' }
    [string] $anchor = Read-XmipOperationWebArgument @read
    [string] $authority = [System.IO.Path]::GetFullPath($layout.Authority)

    # Inside the folder, never beside it: authority-old\ca.pem shares the
    # folder's name as a prefix, and a separator after it tells them apart.
    [string] $inside = [System.IO.Path]::TrimEndingDirectorySeparator($authority) +
    [System.IO.Path]::DirectorySeparatorChar
    [System.StringComparison] $case = [System.StringComparison]::OrdinalIgnoreCase
    [bool] $under = $anchor -ne '' -and
    [System.IO.Path]::GetFullPath($anchor).StartsWith($inside, $case)

    if (-not $under) {
        throw [System.InvalidOperationException]::new(
            "the web host trusts '$anchor', not the System Tests' authority under $authority.")
    }

    return $anchor
}


function Test-XmipWebPartHttps {
    <#
        .SYNOPSIS
            Asks an address over https until it answers or the wait ends:
            returns "answered HTTP <status> after <seconds> s"; throws where
            nothing answered, where the host's certificate does not reach the
            anchor, or where it answered with a server's error.

        .PARAMETER Url
            The address, https://<host>:<port>.

        .PARAMETER TrustAnchor
            The PEM anchors the host's certificate must reach.

        .PARAMETER Wait
            How long a host just started is given to answer.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseSingularNouns', '',
        Justification = 'Https names the scheme; it is no plural.')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Url,

        [Parameter(Mandatory)]
        [string] $TrustAnchor,

        [Parameter()]
        [timespan] $Wait = $script:XmipWebPartAnswerWait
    )

    [System.Security.Cryptography.X509Certificates.X509Certificate2Collection] $anchors = (
        [System.Security.Cryptography.X509Certificates.X509Certificate2Collection]::new())
    $anchors.ImportFromPemFile($TrustAnchor)
    [System.Security.Cryptography.X509Certificates.X509ChainPolicy] $policy = (
        [System.Security.Cryptography.X509Certificates.X509ChainPolicy]::new())
    $policy.TrustMode = 'CustomRootTrust'
    $policy.RevocationMode = 'NoCheck'
    $policy.CustomTrustStore.AddRange($anchors)
    [System.Net.Http.SocketsHttpHandler] $handler = [System.Net.Http.SocketsHttpHandler]::new()
    $handler.SslOptions.CertificateChainPolicy = $policy
    [System.Net.Http.HttpClient] $client = [System.Net.Http.HttpClient]::new($handler)
    $client.Timeout = [timespan]::FromSeconds(10)
    [System.Diagnostics.Stopwatch] $clock = [System.Diagnostics.Stopwatch]::StartNew()

    try {
        $asked = Get-XmipWebPartAnswer -Client $client -Url $Url

        # Asked, not watched: no event says the host listens, nor does what
        # Start-XmipOperationWeb returns name its log. A refused connect comes
        # back at once, so the pause between asks is all an answer waits.
        while ($asked.Status -eq 0 -and -not $asked.Refused -and $clock.Elapsed -lt $Wait) {
            Start-Sleep -Milliseconds 250
            $asked = Get-XmipWebPartAnswer -Client $client -Url $Url
        }
    }
    finally {
        $client.Dispose()
    }

    if ($asked.Refused) {
        throw [System.InvalidOperationException]::new(
            "$Url presented a certificate that does not reach ${TrustAnchor}: $($asked.Fault)")
    }

    if ($asked.Status -eq 0) {
        throw [System.TimeoutException]::new(
            "nothing answered https at $Url within ${Wait}: $($asked.Fault)")
    }

    if ($asked.Status -ge 500) {
        throw [System.InvalidOperationException]::new(
            "$Url answered HTTP $($asked.Status), a server's error.")
    }

    return "answered HTTP $($asked.Status) after $([math]::Round($clock.Elapsed.TotalSeconds, 1)) s"
}


function Get-XmipWebPartAnswer {
    <#
        .SYNOPSIS
            One request to an address: Status, the HTTP status or 0 where
            nothing answered; Refused, whether the TLS handshake refused the
            host's certificate; Fault, the innermost reason.

        .PARAMETER Client
            The client, its TLS chain policy set.

        .PARAMETER Url
            The address.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [System.Net.Http.HttpClient] $Client,

        [Parameter(Mandatory)]
        [string] $Url
    )

    # No answer, or a refused handshake, is all a request can say: .NET has
    # no way to ask it but the throw (Get-XmipWebPartAnswer's Fault).
    try {
        [System.Net.Http.HttpResponseMessage] $response = (
            $Client.GetAsync([uri] $Url).GetAwaiter().GetResult())
        [int] $status = [int] $response.StatusCode
        $response.Dispose()

        return [pscustomobject]@{ Status = $status; Refused = $false; Fault = '' }
    }
    catch [System.Net.Http.HttpRequestException], [System.Threading.Tasks.TaskCanceledException] {
        [System.Exception[]] $chain = @(
            for ($fault = $_.Exception; $null -ne $fault; $fault = $fault.InnerException) {
                $fault
            }
        )

        [type] $handshake = [System.Security.Authentication.AuthenticationException]
        [bool] $refused = @($chain | Where-Object { $_ -is $handshake }).Count -gt 0

        return [pscustomobject]@{ Status = 0; Refused = $refused; Fault = $chain[-1].Message }
    }
}
