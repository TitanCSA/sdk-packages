# Interceptor Keyboard Mouse READ SDK

Windows x64 C++17 SDK for the matching Interceptor Keyboard Mouse READ driver. Install the driver separately.

| Download | Contents |
| --- | --- |
| [Demo installer](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/InterceptorSetup.exe) | Installs the Microsoft-signed demo driver. |
| [SDK source archive](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/Interceptor-Keyboard-Mouse-READ-SDK-1.0.11.26.zip) | `InterceptorRead.h`, `InterceptorRead.cpp`, CMake target `InterceptorRead::SDK` and examples. |
| [Examples archive](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/Interceptor-Keyboard-Mouse-READ-Examples-1.0.11.26.zip) | Seven console examples and build instructions. |
| [SHA-256 checksums](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/SHA256SUMS.txt) | Verify the downloads locally. |

Use the [English first-run and build guide](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/) or the [French first-run guide](https://titancsa.github.io/fr/essayer-interceptor-read/). For the exact signatures, see the [C++ API reference](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/blob/main/docs/API.md).

Include `InterceptorRead.h` and compile `InterceptorRead.cpp` once. `Receive` returns the next batch from the kernel queue. Each entry has a `DeviceID`. Forward one entry with `Send` and release capture with `Close`. `ListDevices` returns currently observed endpoints and opens capture if needed. Run examples as administrator with the viewer stopped. The first successful capture starts the one-hour demo timer.

Use the SDK supplied with the exact installed edition. The commercial SDK adds `Verification(key)` and ships in the commercial package.
