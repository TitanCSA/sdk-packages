"use strict";

const path = require("node:path");
const { promisify } = require("node:util");

const INFINITE = 0xffffffff;
const DeviceType = Object.freeze({ Keyboard: 1, Mouse: 2 });
let api;

function bridge() {
    if (api) return api;
    if (process.platform !== "win32" || process.arch !== "x64") {
        throw new Error("Interceptor Keyboard Mouse READ requires Windows x64 Node.js.");
    }

    const koffi = require("koffi");
    const library = koffi.load(path.join(__dirname, "InterceptorReadC.dll"));
    const abiVersion = library.func("uint32_t icr_abi_version()");
    if (abiVersion() !== 1) throw new Error("Unsupported Interceptor READ bridge ABI.");

    const device = koffi.struct("IcrDevice", {
        endpoint: "uint32_t", type: "uint32_t",
        unit_id: "uint16_t", reserved: "uint16_t",
    });
    const keyboard = koffi.struct({
        unit_id: "uint16_t", make_code: "uint16_t", flags: "uint16_t",
        reserved: "uint16_t", extra_information: "uint32_t",
    });
    const mouse = koffi.struct({
        unit_id: "uint16_t", flags: "uint16_t", button_flags: "uint16_t",
        button_data: "uint16_t", raw_buttons: "uint32_t", x: "int32_t",
        y: "int32_t", extra_information: "uint32_t",
    });
    const packet = koffi.union({ keyboard, mouse });
    const input = koffi.struct("IcrInput", { device, packet });
    koffi.opaque("IcrBatch");
    koffi.opaque("IcrDevices");
    if (koffi.sizeof(device) !== 12 || koffi.sizeof(input) !== 36) {
        throw new Error("Unexpected Interceptor READ bridge layout.");
    }

    const receive = library.func("uint32_t icr_receive(uint32_t, _Out_ IcrBatch **, _Out_ uint32_t *)");
    api = {
        receive: promisify(receive.async),
        batchGet: library.func("uint32_t icr_batch_get(IcrBatch *, uint32_t, _Out_ IcrInput *)"),
        batchFree: library.func("void icr_batch_free(IcrBatch *)"),
        send: library.func("uint32_t icr_send(const IcrInput *)"),
        listDevices: library.func("uint32_t icr_list_devices(_Out_ IcrDevices **, _Out_ uint32_t *)"),
        devicesGet: library.func("uint32_t icr_devices_get(IcrDevices *, uint32_t, _Out_ IcrDevice *)"),
        devicesFree: library.func("void icr_devices_free(IcrDevices *)"),
        close: library.func("uint32_t icr_close()"),
    };
    return api;
}

function check(code) {
    if (code) {
        const error = new Error(`Interceptor Keyboard Mouse READ returned Windows error ${code}.`);
        error.winerror = code;
        throw error;
    }
}

function collect(snapshot, count, readEntry, freeSnapshot, transform) {
    try {
        const values = [];
        for (let index = 0; index < count; index += 1) {
            const item = {};
            check(readEntry(snapshot, index, item));
            values.push(transform(item));
        }
        return values;
    } finally {
        if (snapshot) freeSnapshot(snapshot);
    }
}

function publicDevice({ endpoint, type, unit_id }) {
    return { endpoint, type, unit_id };
}

async function receive(timeout = INFINITE) {
    if (!Number.isInteger(timeout) || timeout < 0 || timeout > INFINITE) {
        throw new RangeError("timeout must fit an unsigned 32-bit integer");
    }
    const native = bridge();
    const snapshot = [null];
    const count = [0];
    check(await native.receive(timeout, snapshot, count));
    return collect(snapshot[0], count[0], native.batchGet, native.batchFree, (input) => {
        const device = publicDevice(input.device);
        if (device.type === DeviceType.Keyboard) return { device, keyboard: input.packet.keyboard };
        if (device.type === DeviceType.Mouse) return { device, mouse: input.packet.mouse };
        throw new Error(`Unknown READ endpoint type ${device.type}`);
    });
}

function send(input) {
    const device = { ...input.device, reserved: 0 };
    if (device.type === DeviceType.Keyboard && input.keyboard) {
        check(bridge().send({ device, packet: { keyboard: input.keyboard } }));
    } else if (device.type === DeviceType.Mouse && input.mouse) {
        check(bridge().send({ device, packet: { mouse: input.mouse } }));
    } else {
        throw new TypeError("The packet type must match its READ device.");
    }
}

function listDevices() {
    const native = bridge();
    const snapshot = [null];
    const count = [0];
    check(native.listDevices(snapshot, count));
    return collect(snapshot[0], count[0], native.devicesGet, native.devicesFree, publicDevice);
}

function close() {
    check(bridge().close());
}

module.exports = { INFINITE, DeviceType, receive, send, listDevices, close };
