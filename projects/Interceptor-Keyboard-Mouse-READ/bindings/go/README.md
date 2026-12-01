# Interceptor Keyboard Mouse READ for Go

Use Go on Windows x64. Install the matching signed READ demo 1.0.11.26 separately. Download the [C bridge archive](https://github.com/TitanCSA/sdk-packages/releases/tag/keyboard-mouse-read-bindings-v1.0.11.26), extract it and supply the absolute path to the reviewed `InterceptorReadC.dll`.

```powershell
go get github.com/TitanCSA/sdk-packages/projects/Interceptor-Keyboard-Mouse-READ/bindings/go@v1.0.11
```

As administrator, open the client after stopping the input viewer:

```go
sdk, err := interceptorread.Open(bridgePath)
if err != nil {
    return err
}
defer sdk.Close()
devices, err := sdk.ListDevices()
```

`Receive(timeout)` returns a batch. Timeouts use milliseconds. The packet corresponding to `Input.Device.Type` has the input data. `Send` submits one packet to `Input.Device`. `Close` releases capture. Windows failures can be checked with `errors.Is(err, syscall.Errno(code))`. The first successful capture starts the demo's per-boot timer.

[Driver and SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
