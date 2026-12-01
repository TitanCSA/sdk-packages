# Interceptor Keyboard Mouse READ C ABI

Build the Windows x64 bridge against the matching demo SDK sources:

```powershell
cmake -S . -B build -A x64 -DREAD_SDK_DIR=C:/path/to/InterceptorRead
cmake --build build --config Release
```

Include `InterceptorReadC.h`, link the import library and ship `InterceptorReadC.dll` with the application. Install the matching signed demo separately and run the application as administrator.

The ABI returns Windows error codes. Check `icr_abi_version()` before using a bridge from an external package. Device identity is carried in `icr_input.device`. `icr_receive` opens capture and returns a snapshot, even when called with a zero timeout. Copy each entry with `icr_batch_get`; release the snapshot with `icr_batch_free`. Device snapshots use the same ownership pattern. `icr_send` accepts one input. `icr_close` releases process capture and aborts a pending receive. Close capture on normal exit.

Code using the same snapshot must finish reading before freeing it. Endpoint IDs can become stale when a device reconnects. Refresh them before targeting an endpoint. The first successful capture starts the demo's per-boot timer.
