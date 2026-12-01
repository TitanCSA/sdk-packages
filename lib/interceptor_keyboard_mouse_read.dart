import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

const infinite = 0xffffffff;

enum DeviceType {
  keyboard(1),
  mouse(2);

  const DeviceType(this.value);
  final int value;

  static DeviceType fromValue(int value) => switch (value) {
    1 => keyboard,
    2 => mouse,
    _ => throw StateError('Unknown READ device type: $value'),
  };
}

final class DeviceId {
  const DeviceId(this.endpoint, this.type, this.unitId);
  final int endpoint;
  final DeviceType type;
  final int unitId;
}

sealed class Packet {}

final class KeyboardPacket extends Packet {
  KeyboardPacket(
    this.unitId,
    this.makeCode, {
    this.flags = 0,
    this.reserved = 0,
    this.extraInformation = 0,
  });
  int unitId, makeCode, flags, reserved, extraInformation;
}

final class MousePacket extends Packet {
  MousePacket(
    this.unitId, {
    this.flags = 0,
    this.buttonFlags = 0,
    this.buttonData = 0,
    this.rawButtons = 0,
    this.x = 0,
    this.y = 0,
    this.extraInformation = 0,
  });
  int unitId,
      flags,
      buttonFlags,
      buttonData,
      rawButtons,
      x,
      y,
      extraInformation;
}

final class Input {
  Input(this.device, this.packet);
  DeviceId device;
  final Packet packet;
}

final class WindowsError implements Exception {
  const WindowsError(this.code);
  final int code;
  @override
  String toString() => 'Interceptor READ Windows error $code';
}

final class _RawDevice extends Struct {
  @Uint32()
  external int endpoint;
  @Uint32()
  external int type;
  @Uint16()
  external int unitId;
  @Uint16()
  external int reserved;

  DeviceId decode() => DeviceId(endpoint, DeviceType.fromValue(type), unitId);

  void encode(DeviceId device) {
    endpoint = device.endpoint;
    type = device.type.value;
    unitId = device.unitId;
    reserved = 0;
  }
}

final class _RawKeyboard extends Struct {
  @Uint16()
  external int unitId;
  @Uint16()
  external int makeCode;
  @Uint16()
  external int flags;
  @Uint16()
  external int reserved;
  @Uint32()
  external int extraInformation;

  KeyboardPacket decode() => KeyboardPacket(
    unitId,
    makeCode,
    flags: flags,
    reserved: reserved,
    extraInformation: extraInformation,
  );
}

final class _RawMouse extends Struct {
  @Uint16()
  external int unitId;
  @Uint16()
  external int flags;
  @Uint16()
  external int buttonFlags;
  @Uint16()
  external int buttonData;
  @Uint32()
  external int rawButtons;
  @Int32()
  external int x;
  @Int32()
  external int y;
  @Uint32()
  external int extraInformation;

  MousePacket decode() => MousePacket(
    unitId,
    flags: flags,
    buttonFlags: buttonFlags,
    buttonData: buttonData,
    rawButtons: rawButtons,
    x: x,
    y: y,
    extraInformation: extraInformation,
  );
}

final class _RawPacket extends Union {
  external _RawKeyboard keyboard;
  external _RawMouse mouse;
}

final class _RawInput extends Struct {
  external _RawDevice device;
  external _RawPacket packet;
}

typedef _HandleOut = Pointer<Pointer<Void>>;

final class Client {
  Client._(String path) : _path = path {
    final library = DynamicLibrary.open(path);
    final abi = library.lookupFunction<Uint32 Function(), int Function()>(
      'icr_abi_version',
    );
    if (abi() != 1 || sizeOf<_RawInput>() != 36 || sizeOf<_RawDevice>() != 12) {
      throw StateError('Unsupported READ bridge ABI');
    }
    _receive = library.lookupFunction<
      Uint32 Function(Uint32, _HandleOut, Pointer<Uint32>),
      int Function(int, _HandleOut, Pointer<Uint32>)
    >('icr_receive');
    _input = library.lookupFunction<
      Uint32 Function(Pointer<Void>, Uint32, Pointer<_RawInput>),
      int Function(Pointer<Void>, int, Pointer<_RawInput>)
    >('icr_batch_get');
    _freeBatch = library.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)
    >('icr_batch_free');
    _send = library.lookupFunction<
      Uint32 Function(Pointer<_RawInput>),
      int Function(Pointer<_RawInput>)
    >('icr_send');
    _devices = library.lookupFunction<
      Uint32 Function(_HandleOut, Pointer<Uint32>),
      int Function(_HandleOut, Pointer<Uint32>)
    >('icr_list_devices');
    _device = library.lookupFunction<
      Uint32 Function(Pointer<Void>, Uint32, Pointer<_RawDevice>),
      int Function(Pointer<Void>, int, Pointer<_RawDevice>)
    >('icr_devices_get');
    _freeDevices = library.lookupFunction<
      Void Function(Pointer<Void>),
      void Function(Pointer<Void>)
    >('icr_devices_free');
    _close = library.lookupFunction<Uint32 Function(), int Function()>(
      'icr_close',
    );
  }

  static Client? _shared;
  final String _path;
  late final int Function(int, _HandleOut, Pointer<Uint32>) _receive;
  late final int Function(Pointer<Void>, int, Pointer<_RawInput>) _input;
  late final void Function(Pointer<Void>) _freeBatch;
  late final int Function(Pointer<_RawInput>) _send;
  late final int Function(_HandleOut, Pointer<Uint32>) _devices;
  late final int Function(Pointer<Void>, int, Pointer<_RawDevice>) _device;
  late final void Function(Pointer<Void>) _freeDevices;
  late final int Function() _close;

  /// Load the reviewed InterceptorReadC.dll from an absolute path.
  static Client open(String path) {
    if (Abi.current() != Abi.windowsX64) {
      throw UnsupportedError('Interceptor READ requires Windows x64');
    }
    final file = File(path);
    if (!file.isAbsolute)
      throw ArgumentError('Use an absolute READ bridge path');
    final canonicalPath = file.resolveSymbolicLinksSync();
    final existing = _shared;
    if (existing != null &&
        existing._path.toLowerCase() != canonicalPath.toLowerCase()) {
      throw StateError('A different READ bridge is already loaded');
    }
    return _shared ??= Client._(canonicalPath);
  }

  /// Receive a batch. Timeouts use milliseconds.
  List<Input> receive([int timeout = infinite]) {
    RangeError.checkValueInInterval(timeout, 0, infinite, 'timeout');
    return using((arena) {
      final handle = arena<Pointer<Void>>();
      final count = arena<Uint32>();
      _check(_receive(timeout, handle, count));
      final snapshot = handle.value;
      try {
        final raw = arena<_RawInput>();
        return List.generate(count.value, (index) {
          _check(_input(snapshot, index, raw));
          final device = raw.ref.device.decode();
          final packet = switch (device.type) {
            DeviceType.keyboard => raw.ref.packet.keyboard.decode(),
            DeviceType.mouse => raw.ref.packet.mouse.decode(),
          };
          return Input(device, packet);
        }, growable: false);
      } finally {
        if (snapshot != nullptr) _freeBatch(snapshot);
      }
    });
  }

  /// Submit one packet to its destination.
  void send(Input input) {
    using((arena) {
      final raw = arena<_RawInput>();
      raw.ref.device.encode(input.device);
      switch ((input.device.type, input.packet)) {
        case (DeviceType.keyboard, KeyboardPacket p):
          raw.ref.packet.keyboard
            ..unitId = p.unitId
            ..makeCode = p.makeCode
            ..flags = p.flags
            ..reserved = p.reserved
            ..extraInformation = p.extraInformation;
        case (DeviceType.mouse, MousePacket p):
          raw.ref.packet.mouse
            ..unitId = p.unitId
            ..flags = p.flags
            ..buttonFlags = p.buttonFlags
            ..buttonData = p.buttonData
            ..rawButtons = p.rawButtons
            ..x = p.x
            ..y = p.y
            ..extraInformation = p.extraInformation;
        default:
          throw ArgumentError('The packet type must match its READ device');
      }
      _check(_send(raw));
    });
  }

  /// List the endpoints the driver has observed.
  List<DeviceId> listDevices() => using((arena) {
    final handle = arena<Pointer<Void>>();
    final count = arena<Uint32>();
    _check(_devices(handle, count));
    final snapshot = handle.value;
    try {
      final raw = arena<_RawDevice>();
      return List.generate(count.value, (index) {
        _check(_device(snapshot, index, raw));
        return raw.ref.decode();
      }, growable: false);
    } finally {
      if (snapshot != nullptr) _freeDevices(snapshot);
    }
  });

  /// Release the process capture and abort a pending read.
  void close() => _check(_close());

  static void _check(int code) {
    if (code != 0) throw WindowsError(code);
  }
}
