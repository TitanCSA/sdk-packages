# Interceptor Keyboard Mouse READ for Node.js

Use Node.js 20 or later on Windows x64 with the signed READ demo 1.0.11.26 installed separately. Run the application as administrator and stop the input viewer before opening capture.

```js
const read = require("interceptor-keyboard-mouse-read-sdk");

async function main() {
    try {
        console.log(read.listDevices());
        for (const input of await read.receive(500)) {
            read.send(input);
        }
    } finally {
        read.close();
    }
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
```

`receive(timeout)` resolves to the queued inputs, or an empty array after the timeout. Timeouts use milliseconds. The wait runs on a native worker. The driver accepts one outstanding receive. Call `close()` to release capture and abort a pending read. Windows errors have a numeric `winerror` property.

`listDevices()` lists endpoints observed by the driver. Each input has a `device` and the corresponding `keyboard` or `mouse` packet. `send(input)` submits one packet to `input.device`. Keep the type consistent with the destination and refresh the device list after reconnecting hardware. Opening the capture starts the demo's per-boot timer.

## Build the package

Build the [C bridge](../c/) against the matching demo SDK. Copy `InterceptorReadC.dll` beside `index.cjs` and run `npm pack`.

[Driver, demo and C++ SDK](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
