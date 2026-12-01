@{
    RootModule = 'InterceptorKeyboardMouseRead.psm1'
    ModuleVersion = '1.0.11.26'
    GUID = 'e00d93ba-fb93-4f69-be91-30d19c239464'
    Author = 'TitanCSA'
    Description = 'Windows x64 PowerShell SDK for Interceptor Keyboard Mouse READ demo.'
    PowerShellVersion = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'Get-InterceptorReadDevice'
        'Receive-InterceptorReadInput'
        'Send-InterceptorReadInput'
        'Close-InterceptorReadContext'
    )
    AliasesToExport = @()
    CmdletsToExport = @()
    VariablesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('Windows', 'Keyboard', 'Mouse', 'SDK')
            LicenseUri = 'https://github.com/TitanCSA/sdk-packages/blob/main/projects/Interceptor-Keyboard-Mouse-READ/bindings/powershell/LICENSE'
            ProjectUri = 'https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/'
        }
    }
}
