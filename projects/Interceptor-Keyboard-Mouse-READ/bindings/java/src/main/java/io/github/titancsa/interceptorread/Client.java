package io.github.titancsa.interceptorread;

import java.io.IOException;
import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.invoke.MethodHandle;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

import static java.lang.foreign.ValueLayout.ADDRESS;
import static java.lang.foreign.ValueLayout.JAVA_INT;
import static java.lang.foreign.ValueLayout.JAVA_SHORT;

public final class Client implements AutoCloseable {
    public static final long INFINITE = 0xFFFF_FFFFL;
    private static final long DEVICE_SIZE = 12;
    private static final long INPUT_SIZE = 36;
    private static final long PACKET = DEVICE_SIZE;
    private static Client shared;
    private final Path path;
    private final Native bridge;

    public enum DeviceType {
        KEYBOARD(1), MOUSE(2);

        private final int code;
        DeviceType(int code) { this.code = code; }
    }

    public record DeviceId(long endpoint, DeviceType type, int unitId) {}
    public sealed interface Packet permits KeyboardPacket, MousePacket {}
    public record KeyboardPacket(int unitId, int makeCode, int flags, int reserved,
                                 long extraInformation) implements Packet {}
    public record MousePacket(int unitId, int flags, int buttonFlags, int buttonData, long rawButtons,
                              int x, int y, long extraInformation) implements Packet {}
    public record Input(DeviceId device, Packet packet) {}

    public static final class WindowsError extends IOException {
        private static final long serialVersionUID = 1L;
        private final int code;

        private WindowsError(int code) {
            super("Interceptor READ Windows error " + Integer.toUnsignedString(code));
            this.code = code;
        }

        public int code() { return code; }
    }

    @SuppressWarnings("restricted")
    private Client(Path path) throws IOException {
        this.path = path;
        this.bridge = new Native(SymbolLookup.libraryLookup(path, Arena.global()));
        if (invoke(() -> (int) bridge.abi.invokeExact()) != 1) {
            throw new IOException("Unsupported READ bridge ABI");
        }
    }

    /** Load the reviewed InterceptorReadC.dll from an absolute path. */
    public static synchronized Client open(Path path) throws IOException {
        Objects.requireNonNull(path, "path");
        if (!System.getProperty("os.name").startsWith("Windows") ||
                !System.getProperty("os.arch").equalsIgnoreCase("amd64")) {
            throw new UnsupportedOperationException("Interceptor READ requires Windows x64");
        }
        if (!path.isAbsolute()) {
            throw new IllegalArgumentException("Use an absolute READ bridge path");
        }
        Path resolved = path.toRealPath();
        if (shared != null && !shared.path.equals(resolved)) {
            throw new IOException("A different READ bridge is already loaded");
        }
        if (shared == null) {
            shared = new Client(resolved);
        }
        return shared;
    }

    /** Wait for a batch. Timeouts use milliseconds. */
    public List<Input> receive(long timeoutMillis) throws IOException {
        int timeout = uint32(timeoutMillis);
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment handle = arena.allocate(ADDRESS);
            MemorySegment count = arena.allocate(JAVA_INT);
            check(invoke(() -> (int) bridge.receive.invokeExact(timeout, handle, count)));
            MemorySegment snapshot = handle.get(ADDRESS, 0);
            try {
                int size = count.get(JAVA_INT, 0);
                List<Input> inputs = new ArrayList<>(size);
                MemorySegment raw = arena.allocate(INPUT_SIZE, JAVA_INT.byteAlignment());
                for (int i = 0; i < size; i++) {
                    final int index = i;
                    check(invoke(() -> (int) bridge.input.invokeExact(snapshot, index, raw)));
                    DeviceId device = readDevice(raw);
                    int unit = ushort(raw, PACKET);
                    Packet packet;
                    if (device.type() == DeviceType.KEYBOARD) {
                        packet = new KeyboardPacket(unit, ushort(raw, PACKET + 2), ushort(raw, PACKET + 4),
                                ushort(raw, PACKET + 6), uint(raw, PACKET + 8));
                    } else {
                        packet = new MousePacket(unit, ushort(raw, PACKET + 2), ushort(raw, PACKET + 4),
                                ushort(raw, PACKET + 6), uint(raw, PACKET + 8),
                                raw.get(JAVA_INT, PACKET + 12), raw.get(JAVA_INT, PACKET + 16),
                                uint(raw, PACKET + 20));
                    }
                    inputs.add(new Input(device, packet));
                }
                return inputs;
            } finally {
                release(bridge.freeBatch, snapshot);
            }
        }
    }

    /** Submit one packet to its destination endpoint. */
    public void send(Input input) throws IOException {
        DeviceId device = input.device();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment raw = arena.allocate(INPUT_SIZE, JAVA_INT.byteAlignment());
            raw.set(JAVA_INT, 0, uint32(device.endpoint()));
            raw.set(JAVA_INT, 4, device.type().code);
            raw.set(JAVA_SHORT, 8, uint16(device.unitId()));
            if (input.packet() instanceof KeyboardPacket key && device.type() == DeviceType.KEYBOARD) {
                raw.set(JAVA_SHORT, PACKET, uint16(key.unitId()));
                raw.set(JAVA_SHORT, PACKET + 2, uint16(key.makeCode()));
                raw.set(JAVA_SHORT, PACKET + 4, uint16(key.flags()));
                raw.set(JAVA_SHORT, PACKET + 6, uint16(key.reserved()));
                raw.set(JAVA_INT, PACKET + 8, uint32(key.extraInformation()));
            } else if (input.packet() instanceof MousePacket mouse && device.type() == DeviceType.MOUSE) {
                raw.set(JAVA_SHORT, PACKET, uint16(mouse.unitId()));
                raw.set(JAVA_SHORT, PACKET + 2, uint16(mouse.flags()));
                raw.set(JAVA_SHORT, PACKET + 4, uint16(mouse.buttonFlags()));
                raw.set(JAVA_SHORT, PACKET + 6, uint16(mouse.buttonData()));
                raw.set(JAVA_INT, PACKET + 8, uint32(mouse.rawButtons()));
                raw.set(JAVA_INT, PACKET + 12, mouse.x());
                raw.set(JAVA_INT, PACKET + 16, mouse.y());
                raw.set(JAVA_INT, PACKET + 20, uint32(mouse.extraInformation()));
            } else {
                throw new IllegalArgumentException("The packet type must match its READ device");
            }
            check(invoke(() -> (int) bridge.send.invokeExact(raw)));
        }
    }

    /** List device endpoints observed by the driver. */
    public List<DeviceId> listDevices() throws IOException {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment handle = arena.allocate(ADDRESS);
            MemorySegment count = arena.allocate(JAVA_INT);
            check(invoke(() -> (int) bridge.devices.invokeExact(handle, count)));
            MemorySegment snapshot = handle.get(ADDRESS, 0);
            try {
                int size = count.get(JAVA_INT, 0);
                List<DeviceId> result = new ArrayList<>(size);
                MemorySegment raw = arena.allocate(DEVICE_SIZE, JAVA_INT.byteAlignment());
                for (int i = 0; i < size; i++) {
                    final int index = i;
                    check(invoke(() -> (int) bridge.device.invokeExact(snapshot, index, raw)));
                    result.add(readDevice(raw));
                }
                return result;
            } finally {
                release(bridge.freeDevices, snapshot);
            }
        }
    }

    /** Release the process capture and abort a pending receive. */
    @Override
    public void close() throws IOException {
        check(invoke(() -> (int) bridge.close.invokeExact()));
    }

    private static DeviceId readDevice(MemorySegment raw) throws IOException {
        DeviceType type = switch (raw.get(JAVA_INT, 4)) {
            case 1 -> DeviceType.KEYBOARD;
            case 2 -> DeviceType.MOUSE;
            default -> throw new IOException("Unknown READ device type");
        };
        return new DeviceId(uint(raw, 0), type, ushort(raw, 8));
    }

    private static int ushort(MemorySegment raw, long offset) {
        return Short.toUnsignedInt(raw.get(JAVA_SHORT, offset));
    }

    private static long uint(MemorySegment raw, long offset) {
        return Integer.toUnsignedLong(raw.get(JAVA_INT, offset));
    }

    private static short uint16(int value) {
        if (value < 0 || value > 0xFFFF) {
            throw new IllegalArgumentException("Value must fit an unsigned 16-bit integer");
        }
        return (short) value;
    }

    private static int uint32(long value) {
        if (value < 0 || value > INFINITE) {
            throw new IllegalArgumentException("Value must fit an unsigned 32-bit integer");
        }
        return (int) value;
    }

    private static void check(int code) throws WindowsError {
        if (code != 0) throw new WindowsError(code);
    }

    @FunctionalInterface
    private interface Call { int invoke() throws Throwable; }

    private static int invoke(Call call) throws IOException {
        try {
            return call.invoke();
        } catch (RuntimeException | Error failure) {
            throw failure;
        } catch (Throwable failure) {
            throw new IOException("READ bridge call failed", failure);
        }
    }

    private static void release(MethodHandle free, MemorySegment snapshot) throws IOException {
        if (snapshot.address() != 0) {
            invoke(() -> {
                free.invokeExact(snapshot);
                return 0;
            });
        }
    }

    private static final class Native {
        final MethodHandle abi, receive, input, freeBatch, send, devices, device, freeDevices, close;

        Native(SymbolLookup lookup) {
            Linker linker = Linker.nativeLinker();
            abi = function(linker, lookup, "icr_abi_version", FunctionDescriptor.of(JAVA_INT));
            receive = function(linker, lookup, "icr_receive", FunctionDescriptor.of(JAVA_INT, JAVA_INT, ADDRESS, ADDRESS));
            input = function(linker, lookup, "icr_batch_get", FunctionDescriptor.of(JAVA_INT, ADDRESS, JAVA_INT, ADDRESS));
            freeBatch = function(linker, lookup, "icr_batch_free", FunctionDescriptor.ofVoid(ADDRESS));
            send = function(linker, lookup, "icr_send", FunctionDescriptor.of(JAVA_INT, ADDRESS));
            devices = function(linker, lookup, "icr_list_devices", FunctionDescriptor.of(JAVA_INT, ADDRESS, ADDRESS));
            device = function(linker, lookup, "icr_devices_get", FunctionDescriptor.of(JAVA_INT, ADDRESS, JAVA_INT, ADDRESS));
            freeDevices = function(linker, lookup, "icr_devices_free", FunctionDescriptor.ofVoid(ADDRESS));
            close = function(linker, lookup, "icr_close", FunctionDescriptor.of(JAVA_INT));
        }

        @SuppressWarnings("restricted")
        private static MethodHandle function(Linker linker, SymbolLookup lookup, String name,
                                             FunctionDescriptor signature) {
            return linker.downcallHandle(lookup.find(name).orElseThrow(), signature);
        }
    }
}
