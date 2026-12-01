# Interceptor Keyboard Mouse READ for Python

Use 64-bit Python 3.9 or later on Windows 10 or 11. Install the matching signed READ demo separately. Run your capture program as administrator and close the input viewer first.

```python
import interceptor_keyboard_mouse_read as read

try:
    devices = read.list_devices()
    print(f"{len(devices)} observed endpoint(s)")
    for packet in read.receive(500):
        read.send(packet)
finally:
    read.close()
```

`receive(milliseconds)` returns a list of input packets. A timeout returns an empty list. `send(packet)` forwards one packet to `packet.device`. A keyboard packet uses `packet.packet.keyboard`, a mouse uses `packet.packet.mouse`. `list_devices()` starts capture if needed. Move the mouse or press a key to make a previously unobserved endpoint appear. Refresh a device ID after reconnecting it.

Windows errors are returned as `OSError` with `winerror`. For example, 2 means the interface is missing, 5 requires elevation and 234 reports that the capture queue overflowed. Call `receive` again to drain queued entries after 234. The first successful capture starts the demo's per-boot timer.

## Build the wheel

Build the [C bridge](../c/) against the reviewed demo SDK. Copy `InterceptorReadC.dll` into `interceptor_keyboard_mouse_read`, then run `python -m build --wheel`. The wheel targets `win_amd64`.

[Driver and C++ SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
