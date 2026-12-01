# Interceptor Keyboard Mouse READ for PHP

Use PHP 8.1 or later with FFI enabled on Windows x64. Install the matching signed READ demo 1.0.11.26 separately. Run your CLI program as administrator and close the input viewer before opening capture.

```php
<?php
require 'vendor/autoload.php';

$read = new TitanCSA\InterceptorRead\Client();
try {
    echo count($read->listDevices()) . " observed endpoints\n";
    foreach ($read->receive(500) as $input) {
        $read->send($input);
    }
} finally {
    $read->close();
}
```

`receive(milliseconds)` returns a batch with a device and typed packet in each entry. A timeout returns an empty list. `send($input)` submits one packet to the selected device. `listDevices()` returns observed endpoints and opens capture if needed. Win32 errors are available through the exception code. The first successful capture starts the demo's per-boot timer.

The Composer archive supplies the matching bridge DLL. To use the source checkout directly, build the [C bridge](../c/) against the two-file demo SDK and pass the path to `InterceptorReadC.dll` to the client constructor.

[Driver and C++ SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
