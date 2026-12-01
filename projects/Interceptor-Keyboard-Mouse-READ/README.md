# Interceptor Keyboard Mouse READ SDK

Windows x64 C++17 SDK for the matching Interceptor Keyboard Mouse READ driver. Install the driver separately.

| Download | Contents |
| --- | --- |
| [Demo installer](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/InterceptorSetup.exe) | Installs the Microsoft-signed demo driver. |
| [SDK source archive](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/Interceptor-Keyboard-Mouse-READ-SDK-1.0.11.26.zip) | `InterceptorRead.h`, `InterceptorRead.cpp`, CMake target `InterceptorRead::SDK` and examples. |
| [Examples archive](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/Interceptor-Keyboard-Mouse-READ-Examples-1.0.11.26.zip) | Seven console examples and build instructions. |
| [SHA-256 checksums](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/releases/download/demo-1.0.11.26-r4/SHA256SUMS.txt) | Verify the downloads locally. |

## Install with a package manager

| Channel | Package or guide |
| --- | --- |
| NuGet native C++ | [`TitanCSA.InterceptorKeyboardMouseRead.Native` 1.0.11.26](https://www.nuget.org/packages/TitanCSA.InterceptorKeyboardMouseRead.Native/1.0.11.26) |
| TitanCSA vcpkg registry | [`interceptor-keyboard-mouse-read` and `interceptor-keyboard-mouse-read-sdk`](https://github.com/TitanCSA/vcpkg-registry/tree/c56a0f31bbf2f0434169d93a195ce3a9e9de2010/ports/interceptor-keyboard-mouse-read-sdk) |
| TitanCSA Conan source index | [`interceptor-keyboard-mouse-read/1.0.11.26`](https://github.com/TitanCSA/sdk-packages/tree/main/conan-index/recipes/interceptor-keyboard-mouse-read) |

For vcpkg, add this registry to `vcpkg-configuration.json`:

```json
{
  "registries": [{
    "kind": "git",
    "repository": "https://github.com/TitanCSA/vcpkg-registry",
    "baseline": "c56a0f31bbf2f0434169d93a195ce3a9e9de2010",
    "packages": ["interceptor-keyboard-mouse-read", "interceptor-keyboard-mouse-read-sdk"]
  }]
}
```

Add `interceptor-keyboard-mouse-read` to your project’s `vcpkg.json` dependencies and run `vcpkg install --triplet x64-windows`. For Conan, register the local `conan-index` directory from this repository and run:

```powershell
conan remote add titancsa ./sdk-packages/conan-index -t local-recipes-index
conan install --requires=interceptor-keyboard-mouse-read/1.0.11.26 -r titancsa --build=missing -s compiler.cppstd=17 -g CMakeDeps -g CMakeToolchain
```

With either CMake integration, use `find_package(InterceptorRead CONFIG REQUIRED)` and link to `InterceptorRead::SDK`. For NuGet, use `Install-Package TitanCSA.InterceptorKeyboardMouseRead.Native -Version 1.0.11.26` in a Windows x64 Visual Studio C++ project with C++17 enabled.

## Other language bindings

[Download the reviewed archives and SHA-256 checksums](https://github.com/TitanCSA/sdk-packages/releases/tag/keyboard-mouse-read-bindings-v1.0.11.26). Open the guide for your language and install the matching signed driver separately.

- [C](bindings/c/)
- [Python](bindings/python/)
- [Node.js and TypeScript](bindings/node/)
- [.NET](bindings/dotnet/)
- [PowerShell](bindings/powershell/)
- [Go](bindings/go/)
- [Rust](bindings/rust/)
- [Java](bindings/java/)
- [PHP](bindings/php/)
- [Ruby](bindings/ruby/)
- [Dart](bindings/dart/)

### Install a binding

For Python on Windows x64, install the reviewed SDK wheel from GitHub:

```powershell
python -m pip install "https://github.com/TitanCSA/sdk-packages/releases/download/keyboard-mouse-read-bindings-v1.0.11.26/interceptor_keyboard_mouse_read-1.0.11.26-py3-none-win_amd64.whl#sha256=7e38e7b9e88c283c6b7e30e41c3883c0093e9375abdf7622d1b3eff253281de7"
```

For Conda, the TitanCSA channel contains Windows x64 builds for CPython 3.10 through 3.15:

```powershell
conda install --override-channels -c "https://raw.githubusercontent.com/TitanCSA/sdk-packages/8695b889e0dc3ec707f662134be509d51bc45e6c/conda-channel" -c conda-forge interceptor-keyboard-mouse-read=1.0.11.26
```

For Node.js, install the GitHub package archive:

```powershell
npm install "https://github.com/TitanCSA/sdk-packages/releases/download/keyboard-mouse-read-bindings-v1.0.11.26/interceptor-keyboard-mouse-read-sdk-1.0.11.tgz"
```

For .NET 8+, use [`TitanCSA.InterceptorKeyboardMouseRead.SDK` 1.0.11.26](https://www.nuget.org/packages/TitanCSA.InterceptorKeyboardMouseRead.SDK/1.0.11.26):

```powershell
dotnet add package TitanCSA.InterceptorKeyboardMouseRead.SDK --version 1.0.11.26
```

For Go, use [the module guide](bindings/go/) and download the C bridge DLL from the bindings release. For PowerShell, extract the module archive and import its `.psd1` file from the extracted directory.

### Rust, Java, PHP, Ruby and Dart

**Rust.** Add this registry in your project's `.cargo/config.toml`, then use `cargo add interceptor-keyboard-mouse-read@=1.0.11 --registry titancsa`.

```toml
[registries.titancsa]
index = "sparse+https://raw.githubusercontent.com/TitanCSA/sdk-packages/1c472d1f655971e20db28e35f428a03ce80960a4/cargo-index/"
```

**Java.** Add this Maven repository and the matching artifact. Run Java 22+ on Windows x64 with the C bridge and the native-access flag in the [Java guide](bindings/java/).

```xml
<repositories>
  <repository>
    <id>titancsa-read</id>
    <url>https://raw.githubusercontent.com/TitanCSA/sdk-packages/3404b401188527ace1e9c7f4d4b4d18c78c89ea3/maven-channel</url>
    <releases><checksumPolicy>fail</checksumPolicy></releases>
  </repository>
</repositories>
<dependencies>
  <dependency>
    <groupId>io.github.titancsa</groupId>
    <artifactId>interceptor-keyboard-mouse-read</artifactId>
    <version>1.0.11</version>
  </dependency>
</dependencies>
```

JitPack also serves the Java SDK. Add the [JitPack repository](https://jitpack.io) at `https://jitpack.io` and use the exact Maven coordinates `com.github.TitanCSA:sdk-packages:read-java-v1.0.11-r3`.

**PHP.** Enable FFI on Windows x64 and use the TitanCSA Composer channel.

```powershell
composer config repositories.titancsa-read composer https://raw.githubusercontent.com/TitanCSA/sdk-packages/b5a619d5112224c64f786076072b333ef950a422/composer-channel
composer require titancsa/interceptor-keyboard-mouse-read:1.0.11
```

**Ruby.** Use 64-bit RubyInstaller with UCRT and the Fiddle extension.

```powershell
gem install interceptor_keyboard_mouse_read --version 1.0.11 --clear-sources --source https://raw.githubusercontent.com/TitanCSA/sdk-packages/d13fb42c766bbb17f803ee0eeab971273708bc9b/rubygems-channel
```

**Dart.** Use Dart 3.7 or later and install from [pub.dev](https://pub.dev/packages/interceptor_keyboard_mouse_read/versions/1.0.11). Supply the C bridge DLL when you open the SDK.

```powershell
dart pub add interceptor_keyboard_mouse_read:1.0.11
```

The [pinned Git source](https://github.com/TitanCSA/sdk-packages/tree/0859a8e90f30be89d29a7e3c0ebd70cbe939f8d0) is also available.

## First-run check

Use the [English first-run and build guide](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/) or the [French first-run guide](https://titancsa.github.io/fr/essayer-interceptor-read/). For the exact signatures, see the [C++ API reference](https://github.com/TitanCSA/Interceptor-Keyboard-Mouse-READ/blob/main/docs/API.md).

Include `InterceptorRead.h` and compile `InterceptorRead.cpp` once. `Receive` returns the next batch from the kernel queue. Each entry has a `DeviceID`. Forward one entry with `Send` and release capture with `Close`. `ListDevices` returns currently observed endpoints and opens capture if needed. Run examples as administrator with the viewer stopped. The first successful capture starts the one-hour demo timer.

Use the SDK supplied with the exact installed edition. The commercial SDK adds `Verification(key)` and ships in the commercial package.

## Publication checks

Run `python scripts/verify_read_publication.py --online` from the catalog root to check the published package files, checksums and entry points. The demo, example and SDK ZIPs served by ConfigCSA must match the GitHub release. [GitHub Actions](https://github.com/TitanCSA/sdk-packages/actions/workflows/verify-read-publication.yml) runs the same check when the publication manifest changes.
