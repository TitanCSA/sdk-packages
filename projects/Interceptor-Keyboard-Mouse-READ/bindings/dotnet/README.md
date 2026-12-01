# Interceptor Keyboard Mouse READ for .NET

Use .NET 8 or later on Windows x64 and install the matching signed READ demo 1.0.11.26. Run your example as administrator and close the input viewer first.

```csharp
using TitanCSA.InterceptorKeyboardMouseRead;

try
{
    Console.WriteLine($"{Read.ListDevices().Length} observed endpoints");
    foreach (var input in Read.Receive(500))
        Read.Send(input);
}
finally
{
    Read.Close();
}
```

`Receive` returns the next batch from the driver. Its timeout is in milliseconds. Use `Input.Device` to identify the endpoint and choose the matching packet type. `Send` submits one input. `ListDevices` reports endpoints observed since capture opened. Open capture starts the demo's per-boot timer. Windows errors are exposed as `Win32Exception.NativeErrorCode`.

Build the [C bridge](../c/) against the matching demo SDK, then run `dotnet pack -p:ReadBridgePath=C:/path/to/InterceptorReadC.dll`.

[Driver, demo and SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
