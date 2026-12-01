//! Rust bindings for the Windows x64 Interceptor Keyboard Mouse READ C ABI.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use std::ffi::c_void;
use std::io;
use std::mem::{size_of, transmute_copy};
use std::os::windows::ffi::OsStrExt;
use std::path::{Path, PathBuf};
use std::ptr;
use std::sync::{Arc, Mutex};

pub const INFINITE: u32 = u32::MAX;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum DeviceType {
    Keyboard,
    Mouse,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct DeviceId {
    pub endpoint: u32,
    pub device_type: DeviceType,
    pub unit_id: u16,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub struct KeyboardPacket {
    pub unit_id: u16,
    pub make_code: u16,
    pub flags: u16,
    pub reserved: u16,
    pub extra_information: u32,
}

#[repr(C)]
#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub struct MousePacket {
    pub unit_id: u16,
    pub flags: u16,
    pub button_flags: u16,
    pub button_data: u16,
    pub raw_buttons: u32,
    pub x: i32,
    pub y: i32,
    pub extra_information: u32,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Packet {
    Keyboard(KeyboardPacket),
    Mouse(MousePacket),
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Input {
    pub device: DeviceId,
    pub packet: Packet,
}

#[repr(C)]
#[derive(Default)]
struct RawDevice {
    endpoint: u32,
    kind: u32,
    unit_id: u16,
    reserved: u16,
}

impl From<DeviceId> for RawDevice {
    fn from(device: DeviceId) -> Self {
        Self {
            endpoint: device.endpoint,
            kind: match device.device_type {
                DeviceType::Keyboard => 1,
                DeviceType::Mouse => 2,
            },
            unit_id: device.unit_id,
            reserved: 0,
        }
    }
}

impl TryFrom<RawDevice> for DeviceId {
    type Error = io::Error;

    fn try_from(raw: RawDevice) -> io::Result<Self> {
        let device_type = match raw.kind {
            1 => DeviceType::Keyboard,
            2 => DeviceType::Mouse,
            _ => {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    "Unknown READ device type",
                ))
            }
        };
        Ok(Self {
            endpoint: raw.endpoint,
            device_type,
            unit_id: raw.unit_id,
        })
    }
}

#[repr(C)]
union RawPacket {
    keyboard: KeyboardPacket,
    mouse: MousePacket,
}

impl Default for RawPacket {
    fn default() -> Self {
        Self {
            mouse: MousePacket::default(),
        }
    }
}

#[repr(C)]
#[derive(Default)]
struct RawInput {
    device: RawDevice,
    packet: RawPacket,
}

const _: () = {
    assert!(size_of::<RawDevice>() == 12);
    assert!(size_of::<RawInput>() == 36);
};

type FreeSnapshot = unsafe extern "C" fn(*mut c_void);
type GetInput = unsafe extern "C" fn(*const c_void, u32, *mut RawInput) -> u32;
type GetDevice = unsafe extern "C" fn(*const c_void, u32, *mut RawDevice) -> u32;
type Receive = unsafe extern "C" fn(u32, *mut *mut c_void, *mut u32) -> u32;
type ListDevices = unsafe extern "C" fn(*mut *mut c_void, *mut u32) -> u32;
type SendInput = unsafe extern "C" fn(*const RawInput) -> u32;
type Close = unsafe extern "C" fn() -> u32;

struct Snapshot {
    handle: *mut c_void,
    release: FreeSnapshot,
}

impl Drop for Snapshot {
    fn drop(&mut self) {
        if !self.handle.is_null() {
            unsafe { (self.release)(self.handle) };
        }
    }
}

const LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR: u32 = 0x0000_0100;
const LOAD_LIBRARY_SEARCH_SYSTEM32: u32 = 0x0000_0800;

#[link(name = "kernel32")]
extern "system" {
    fn LoadLibraryExW(name: *const u16, reserved: isize, flags: u32) -> isize;
    fn GetProcAddress(module: isize, name: *const u8) -> *mut c_void;
    fn FreeLibrary(module: isize) -> i32;
}

struct Module(isize);

impl Drop for Module {
    fn drop(&mut self) {
        unsafe { FreeLibrary(self.0) };
    }
}

impl Module {
    unsafe fn open(path: &Path) -> io::Result<Self> {
        let mut path: Vec<u16> = path.as_os_str().encode_wide().collect();
        if path.contains(&0) {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "READ bridge path contains a null",
            ));
        }
        path.push(0);
        let handle = LoadLibraryExW(
            path.as_ptr(),
            0,
            LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32,
        );
        if handle == 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(Self(handle))
        }
    }

    unsafe fn function<T: Copy>(&self, name: &[u8]) -> io::Result<T> {
        debug_assert_eq!(size_of::<T>(), size_of::<*mut c_void>());
        let pointer = GetProcAddress(self.0, name.as_ptr());
        if pointer.is_null() {
            Err(io::Error::last_os_error())
        } else {
            Ok(transmute_copy(&pointer))
        }
    }
}

struct Bridge {
    _module: Module,
    receive: Receive,
    input: GetInput,
    free_batch: FreeSnapshot,
    send: SendInput,
    devices: ListDevices,
    device: GetDevice,
    free_devices: FreeSnapshot,
    close: Close,
}

static SHARED: Mutex<Option<(PathBuf, Arc<Bridge>)>> = Mutex::new(None);

pub struct Client(Arc<Bridge>);

impl Client {
    /// Load the bridge at an absolute path and use its process-wide capture.
    ///
    /// # Safety
    /// The caller must supply the reviewed InterceptorReadC.dll for ABI 1.
    /// Loading a DLL executes its initialization code.
    pub unsafe fn open(path: impl AsRef<Path>) -> io::Result<Self> {
        let path = path.as_ref();
        if !path.is_absolute() {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "Use an absolute READ bridge path",
            ));
        }
        let path = path.canonicalize()?;
        let mut shared = SHARED
            .lock()
            .map_err(|_| io::Error::other("READ bridge lock is poisoned"))?;
        if let Some((loaded_path, bridge)) = shared.as_ref() {
            if path != *loaded_path {
                return Err(io::Error::new(
                    io::ErrorKind::AlreadyExists,
                    "A different READ bridge is loaded",
                ));
            }
            return Ok(Self(bridge.clone()));
        }
        let module = Module::open(&path)?;
        let abi_version: unsafe extern "C" fn() -> u32 = module.function(b"icr_abi_version\0")?;
        if abi_version() != 1 {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "Unsupported READ bridge ABI",
            ));
        }
        let bridge = Arc::new(Bridge {
            receive: module.function(b"icr_receive\0")?,
            input: module.function(b"icr_batch_get\0")?,
            free_batch: module.function(b"icr_batch_free\0")?,
            send: module.function(b"icr_send\0")?,
            devices: module.function(b"icr_list_devices\0")?,
            device: module.function(b"icr_devices_get\0")?,
            free_devices: module.function(b"icr_devices_free\0")?,
            close: module.function(b"icr_close\0")?,
            _module: module,
        });
        *shared = Some((path, bridge.clone()));
        Ok(Self(bridge))
    }

    /// Read the next input batch. A timeout is in milliseconds.
    pub fn receive(&self, timeout_ms: u32) -> io::Result<Vec<Input>> {
        let mut batch = Snapshot {
            handle: ptr::null_mut(),
            release: self.0.free_batch,
        };
        let mut count = 0;
        check(unsafe { (self.0.receive)(timeout_ms, &mut batch.handle, &mut count) })?;
        let mut inputs = Vec::with_capacity(count as usize);
        for index in 0..count {
            let mut raw = RawInput::default();
            check(unsafe { (self.0.input)(batch.handle, index, &mut raw) })?;
            let device = DeviceId::try_from(raw.device)?;
            let packet = match device.device_type {
                DeviceType::Keyboard => Packet::Keyboard(unsafe { raw.packet.keyboard }),
                DeviceType::Mouse => Packet::Mouse(unsafe { raw.packet.mouse }),
            };
            inputs.push(Input { device, packet });
        }
        Ok(inputs)
    }

    /// Submit one packet to the input's device endpoint.
    pub fn send(&self, input: Input) -> io::Result<()> {
        let packet = match (input.device.device_type, input.packet) {
            (DeviceType::Keyboard, Packet::Keyboard(keyboard)) => RawPacket { keyboard },
            (DeviceType::Mouse, Packet::Mouse(mouse)) => RawPacket { mouse },
            _ => {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidInput,
                    "READ device and packet types differ",
                ))
            }
        };
        let raw = RawInput {
            device: input.device.into(),
            packet,
        };
        check(unsafe { (self.0.send)(&raw) })
    }

    /// List endpoints the driver has observed during capture.
    pub fn list_devices(&self) -> io::Result<Vec<DeviceId>> {
        let mut devices = Snapshot {
            handle: ptr::null_mut(),
            release: self.0.free_devices,
        };
        let mut count = 0;
        check(unsafe { (self.0.devices)(&mut devices.handle, &mut count) })?;
        let mut result = Vec::with_capacity(count as usize);
        for index in 0..count {
            let mut raw = RawDevice::default();
            check(unsafe { (self.0.device)(devices.handle, index, &mut raw) })?;
            result.push(DeviceId::try_from(raw)?);
        }
        Ok(result)
    }

    /// Release process capture and abort a pending receive.
    pub fn close(&self) -> io::Result<()> {
        check(unsafe { (self.0.close)() })
    }
}

fn check(code: u32) -> io::Result<()> {
    if code == 0 {
        Ok(())
    } else {
        Err(io::Error::from_raw_os_error(code as i32))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bridge() -> io::Result<()> {
        let Some(path) = std::env::var_os("INTERCEPTOR_READ_BRIDGE_TEST_DLL") else {
            return Ok(());
        };
        let read = unsafe { Client::open(path)? };
        let result = if std::env::var_os("INTERCEPTOR_READ_BRIDGE_TEST_FIXTURE").is_some() {
            check_fixture(&read)
        } else {
            assert_eq!(read.list_devices().unwrap_err().raw_os_error(), Some(2));
            assert_eq!(read.receive(0).unwrap_err().raw_os_error(), Some(2));
            Ok(())
        };
        read.close()?;
        result
    }

    fn check_fixture(read: &Client) -> io::Result<()> {
        let devices = read.list_devices()?;
        assert_eq!(devices.len(), 2);
        assert_eq!(devices[0].endpoint, 31);
        assert_eq!(devices[1].device_type, DeviceType::Mouse);
        assert!(read.receive(0)?.is_empty());
        let inputs = read.receive(250)?;
        assert_eq!(inputs.len(), 2);
        let mut key = inputs[0];
        let Packet::Keyboard(ref mut keyboard) = key.packet else {
            panic!("expected keyboard packet");
        };
        assert_eq!(keyboard.extra_information, 0xfedcba98);
        key.device.endpoint = 99;
        keyboard.make_code = 60;
        let mut mouse = inputs[1];
        let Packet::Mouse(ref mut movement) = mouse.packet else {
            panic!("expected mouse packet");
        };
        assert_eq!(movement.x, -8192);
        assert_eq!(movement.button_data, 0xff88);
        movement.x = -1;
        read.send(key)?;
        read.send(mouse)
    }
}
