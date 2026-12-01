# Interceptor Keyboard Mouse READ for Rust

Use Windows x64 and install the matching signed READ demo 1.0.11.26. Download the [C bridge archive](https://github.com/TitanCSA/sdk-packages/releases/tag/keyboard-mouse-read-bindings-v1.0.11.26) and verify its SHA-256. Run capture applications as administrator and stop the input viewer first.

```rust
use interceptor_keyboard_mouse_read::Client;

let read = unsafe { Client::open(bridge_path)? };
let result = read.list_devices();
read.close()?;
let devices = result?;
```

Pass an absolute path to the reviewed `InterceptorReadC.dll`. `receive(timeout_ms)` returns a batch. A timeout returns an empty vector. `send(input)` submits one packet to its device. Use `close()` to release capture. The first successful capture starts the demo's per-boot timer. Windows failures are available through `std::io::Error::raw_os_error()`.

[Driver and SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
