"""Windows x64 binding for Interceptor Keyboard Mouse READ demo."""

import ctypes as C
from enum import IntEnum
from functools import lru_cache
import operator
import os
from pathlib import Path

__all__ = [
    "INFINITE", "DeviceType", "DeviceId", "KeyboardPacket", "MousePacket", "Input",
    "receive", "send", "list_devices", "close",
]

INFINITE = 0xFFFFFFFF


class DeviceType(IntEnum):
    KEYBOARD = 1
    MOUSE = 2


class DeviceId(C.Structure):
    _fields_ = [
        ("endpoint", C.c_uint32), ("type", C.c_uint32),
        ("unit_id", C.c_uint16), ("_reserved", C.c_uint16),
    ]


class KeyboardPacket(C.Structure):
    _fields_ = [
        ("unit_id", C.c_uint16), ("make_code", C.c_uint16),
        ("flags", C.c_uint16), ("reserved", C.c_uint16),
        ("extra_information", C.c_uint32),
    ]


class MousePacket(C.Structure):
    _fields_ = [
        ("unit_id", C.c_uint16), ("flags", C.c_uint16),
        ("button_flags", C.c_uint16), ("button_data", C.c_uint16),
        ("raw_buttons", C.c_uint32), ("x", C.c_int32), ("y", C.c_int32),
        ("extra_information", C.c_uint32),
    ]


class _Packet(C.Union):
    _fields_ = [("keyboard", KeyboardPacket), ("mouse", MousePacket)]


class Input(C.Structure):
    _fields_ = [("device", DeviceId), ("packet", _Packet)]


@lru_cache(maxsize=1)
def _bridge():
    if os.name != "nt" or C.sizeof(C.c_void_p) != 8:
        raise OSError("Interceptor Keyboard Mouse READ requires Windows x64 Python.")
    bridge = C.CDLL(str(Path(__file__).with_name("InterceptorReadC.dll")))
    bridge.icr_abi_version.argtypes = []
    bridge.icr_abi_version.restype = C.c_uint32
    if bridge.icr_abi_version() != 1:
        raise OSError("Unsupported Interceptor READ bridge ABI.")
    signatures = {
        "icr_receive": (C.c_uint32, [C.c_uint32, C.POINTER(C.c_void_p), C.POINTER(C.c_uint32)]),
        "icr_batch_get": (C.c_uint32, [C.c_void_p, C.c_uint32, C.POINTER(Input)]),
        "icr_batch_free": (None, [C.c_void_p]),
        "icr_send": (C.c_uint32, [C.POINTER(Input)]),
        "icr_list_devices": (C.c_uint32, [C.POINTER(C.c_void_p), C.POINTER(C.c_uint32)]),
        "icr_devices_get": (C.c_uint32, [C.c_void_p, C.c_uint32, C.POINTER(DeviceId)]),
        "icr_devices_free": (None, [C.c_void_p]),
        "icr_close": (C.c_uint32, []),
    }
    for name, (result, arguments) in signatures.items():
        function = getattr(bridge, name)
        function.restype = result
        function.argtypes = arguments
    return bridge


def _check(code):
    if code:
        raise C.WinError(code)


def _collect(open_snapshot, read_entry, free_snapshot, item_type, *arguments):
    snapshot = C.c_void_p()
    count = C.c_uint32()
    _check(open_snapshot(*arguments, C.byref(snapshot), C.byref(count)))
    try:
        values = []
        for index in range(count.value):
            item = item_type()
            _check(read_entry(snapshot, index, C.byref(item)))
            values.append(item)
        return values
    finally:
        if snapshot:
            free_snapshot(snapshot)


def receive(timeout=INFINITE):
    """Return queued inputs. Timeout is in milliseconds. Use zero to poll."""
    timeout = operator.index(timeout)
    if not 0 <= timeout <= INFINITE:
        raise ValueError("timeout must fit an unsigned 32-bit integer")
    api = _bridge()
    return _collect(api.icr_receive, api.icr_batch_get, api.icr_batch_free, Input, timeout)


def send(input):
    """Queue one input for the endpoint identified by its device field."""
    if not isinstance(input, Input):
        raise TypeError("send expects an Input")
    _check(_bridge().icr_send(C.byref(input)))


def list_devices():
    """Return keyboard and mouse endpoints observed by the driver."""
    api = _bridge()
    return _collect(api.icr_list_devices, api.icr_devices_get, api.icr_devices_free, DeviceId)


def close():
    """Release capture for the process."""
    _check(_bridge().icr_close())
