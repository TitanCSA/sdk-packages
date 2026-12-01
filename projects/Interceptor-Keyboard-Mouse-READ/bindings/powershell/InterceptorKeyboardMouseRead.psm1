if (-not $IsWindows -or [System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') {
    throw 'Interceptor Keyboard Mouse READ requires Windows x64 PowerShell.'
}

Add-Type -Path (Join-Path $PSScriptRoot 'InterceptorKeyboardMouseRead.SDK.dll') -ErrorAction Stop

function Get-InterceptorReadDevice {
    [CmdletBinding()]
    param()

    [TitanCSA.InterceptorKeyboardMouseRead.Read]::ListDevices()
}

function Receive-InterceptorReadInput {
    [CmdletBinding()]
    param([uint32]$TimeoutMilliseconds = [uint32]::MaxValue)

    [TitanCSA.InterceptorKeyboardMouseRead.Read]::Receive($TimeoutMilliseconds)
}

function Send-InterceptorReadInput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [TitanCSA.InterceptorKeyboardMouseRead.Input]$InputObject
    )

    process {
        [TitanCSA.InterceptorKeyboardMouseRead.Read]::Send($InputObject)
    }
}

function Close-InterceptorReadContext {
    [CmdletBinding()]
    param()

    [TitanCSA.InterceptorKeyboardMouseRead.Read]::Close()
}

Export-ModuleMember -Function Get-InterceptorReadDevice, Receive-InterceptorReadInput, Send-InterceptorReadInput, Close-InterceptorReadContext
