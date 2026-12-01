# Interceptor Keyboard Mouse READ for PowerShell

Use PowerShell 7.4 or later on Windows x64. Install the matching signed READ demo 1.0.11.26 and start PowerShell as administrator. Stop the input viewer before opening capture.

Extract the module archive and import its manifest. The same directory contains the module and its two DLLs.

```powershell
Import-Module .\InterceptorKeyboardMouseRead\InterceptorKeyboardMouseRead.psd1
try {
    Get-InterceptorReadDevice
    Receive-InterceptorReadInput -TimeoutMilliseconds 500 | Send-InterceptorReadInput
} finally {
    Close-InterceptorReadContext
}
```

`Receive-InterceptorReadInput` reads one batch and writes its packets to the pipeline. Inspect `$inputObject.Device.Type` before using its keyboard or mouse fields. `Send-InterceptorReadInput` submits each packet to its device. Use `Close-InterceptorReadContext` when you finish. Capture starts the demo's per-boot timer. Windows error codes are available on the inner `Win32Exception`.

[Driver and C++ SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
