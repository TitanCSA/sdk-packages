# Interceptor Keyboard Mouse READ for Dart

Use Dart 3.7 or later on Windows x64. Install the matching signed READ demo 1.0.11.26. Download the [C bridge archive](https://github.com/TitanCSA/sdk-packages/releases/tag/keyboard-mouse-read-bindings-v1.0.11.26), verify its SHA-256, and extract `InterceptorReadC.dll`. Run the app as administrator and stop the input viewer first. The package's `example/main.dart` takes the absolute DLL path and prints the number of observed endpoints.

```dart
final read = Client.open(absoluteBridgePath);
try {
  print(read.listDevices().length);
  for (final input in read.receive(500)) {
    read.send(input);
  }
} finally {
  read.close();
}
```

`receive(milliseconds)` waits synchronously inside the calling isolate. Use a worker isolate to keep a Flutter UI responsive. Input packets carry the destination in `input.device`. Use `close()` to release capture. The first successful capture starts the demo's per-boot timer.

[Driver and C++ SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
