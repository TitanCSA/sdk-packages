using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;

namespace TitanCSA.InterceptorKeyboardMouseRead;

public enum DeviceType : uint { Keyboard = 1, Mouse = 2 }

[StructLayout(LayoutKind.Sequential)]
public struct DeviceId
{
    public uint Endpoint;
    public DeviceType Type;
    public ushort UnitId;
    internal ushort Reserved;
}

[StructLayout(LayoutKind.Sequential)]
public struct KeyboardPacket
{
    public ushort UnitId;
    public ushort MakeCode;
    public ushort Flags;
    public ushort Reserved;
    public uint ExtraInformation;
}

[StructLayout(LayoutKind.Sequential)]
public struct MousePacket
{
    public ushort UnitId;
    public ushort Flags;
    public ushort ButtonFlags;
    public ushort ButtonData;
    public uint RawButtons;
    public int X;
    public int Y;
    public uint ExtraInformation;
}

[StructLayout(LayoutKind.Explicit)]
public struct Packet
{
    [FieldOffset(0)] public KeyboardPacket Keyboard;
    [FieldOffset(0)] public MousePacket Mouse;
}

[StructLayout(LayoutKind.Sequential)]
public struct Input
{
    public DeviceId Device;
    public Packet Packet;
}

[SupportedOSPlatform("windows")]
public static class Read
{
    public const uint Infinite = uint.MaxValue;
    private static readonly Lazy<bool> Bridge = new(() =>
    {
        if (!OperatingSystem.IsWindows() || RuntimeInformation.ProcessArchitecture != Architecture.X64)
            throw new PlatformNotSupportedException("Interceptor Keyboard Mouse READ requires Windows x64.");
        if (Native.icr_abi_version() != 1)
            throw new InvalidOperationException("Unsupported Interceptor READ bridge ABI.");
        return true;
    });

    public static Input[] Receive(uint timeoutMilliseconds = Infinite)
    {
        _ = Bridge.Value;
        Check(Native.icr_receive(timeoutMilliseconds, out var batch, out var count));
        try
        {
            if (count == 0) return Array.Empty<Input>();
            var result = new Input[count];
            for (uint index = 0; index < count; index++)
                Check(Native.icr_batch_get(batch, index, out result[index]));
            return result;
        }
        finally
        {
            if (batch != IntPtr.Zero) Native.icr_batch_free(batch);
        }
    }

    public static void Send(Input input)
    {
        _ = Bridge.Value;
        Check(Native.icr_send(in input));
    }

    public static DeviceId[] ListDevices()
    {
        _ = Bridge.Value;
        Check(Native.icr_list_devices(out var devices, out var count));
        try
        {
            if (count == 0) return Array.Empty<DeviceId>();
            var result = new DeviceId[count];
            for (uint index = 0; index < count; index++)
                Check(Native.icr_devices_get(devices, index, out result[index]));
            return result;
        }
        finally
        {
            if (devices != IntPtr.Zero) Native.icr_devices_free(devices);
        }
    }

    public static void Close()
    {
        _ = Bridge.Value;
        Check(Native.icr_close());
    }

    private static void Check(uint error)
    {
        if (error != 0) throw new Win32Exception(unchecked((int)error));
    }

    private static class Native
    {
        private const string Library = "InterceptorReadC.dll";

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_abi_version();

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_receive(uint timeout, out IntPtr batch, out uint count);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_batch_get(IntPtr batch, uint index, out Input input);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern void icr_batch_free(IntPtr batch);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_send(in Input input);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_list_devices(out IntPtr devices, out uint count);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_devices_get(IntPtr devices, uint index, out DeviceId device);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern void icr_devices_free(IntPtr devices);

        [DllImport(Library, CallingConvention = CallingConvention.Cdecl, ExactSpelling = true)]
        internal static extern uint icr_close();
    }
}
