function Test-XmipOperationWebAnswering {
    <#
        .SYNOPSIS
            Whether something already listens where a web host would.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Url
    )

    [uri] $address = $Url
    [string] $reach = ($address.Host -in '0.0.0.0', '+', '*') ? '127.0.0.1' : $address.Host
    [System.Net.Sockets.TcpClient] $client = [System.Net.Sockets.TcpClient]::new()

    try {
        $client.Connect($reach, $address.Port)
        return $true
    }
    catch [System.Net.Sockets.SocketException] {
        # Refused is a SocketException: a connect has no other answer that
        # every target gives, the listener table not being read on macOS.
        return $false
    }
    finally {
        $client.Dispose()
    }
}
