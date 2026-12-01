//go:build windows && amd64

package interceptorread

import (
	"fmt"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"syscall"
	"unsafe"
)

type DeviceType uint32

const (
	Keyboard DeviceType = 1
	Mouse    DeviceType = 2
	Infinite uint32     = ^uint32(0)
)

type DeviceID struct {
	Endpoint uint32
	Type     DeviceType
	UnitID   uint16
	_        uint16
}

type KeyboardPacket struct {
	UnitID           uint16
	MakeCode         uint16
	Flags            uint16
	Reserved         uint16
	ExtraInformation uint32
}

type MousePacket struct {
	UnitID           uint16
	Flags            uint16
	ButtonFlags      uint16
	ButtonData       uint16
	RawButtons       uint32
	X                int32
	Y                int32
	ExtraInformation uint32
}

type Input struct {
	Device   DeviceID
	Keyboard KeyboardPacket
	Mouse    MousePacket
}

type wireInput struct {
	device DeviceID
	packet [6]uint32
}

// Client represents the process-wide READ connection.
type Client struct {
	receive     *syscall.Proc
	batchGet    *syscall.Proc
	batchFree   *syscall.Proc
	send        *syscall.Proc
	devices     *syscall.Proc
	deviceGet   *syscall.Proc
	devicesFree *syscall.Proc
	close       *syscall.Proc
}

var shared struct {
	sync.Mutex
	client *Client
	path   string
}

// Open loads a reviewed InterceptorReadC.dll from a path supplied by the
// application. The bridge stays loaded for the process lifetime.
func Open(bridgePath string) (*Client, error) {
	if !filepath.IsAbs(bridgePath) {
		return nil, fmt.Errorf("READ bridge requires an absolute DLL path")
	}
	bridgePath = filepath.Clean(bridgePath)
	shared.Lock()
	defer shared.Unlock()
	if shared.client != nil {
		if !strings.EqualFold(shared.path, bridgePath) {
			return nil, fmt.Errorf("a different READ bridge is already loaded")
		}
		return shared.client, nil
	}

	dll, err := syscall.LoadDLL(bridgePath)
	if err != nil {
		return nil, err
	}
	loaded := false
	defer func() {
		if !loaded {
			_ = dll.Release()
		}
	}()

	version, err := dll.FindProc("icr_abi_version")
	if err != nil {
		return nil, err
	}
	abi, _, _ := version.Call()
	if abi != 1 || unsafe.Sizeof(DeviceID{}) != 12 || unsafe.Sizeof(wireInput{}) != 36 {
		return nil, fmt.Errorf("unsupported READ bridge ABI %d", abi)
	}

	client := &Client{}
	functions := []struct {
		name string
		into **syscall.Proc
	}{
		{"icr_receive", &client.receive}, {"icr_batch_get", &client.batchGet},
		{"icr_batch_free", &client.batchFree}, {"icr_send", &client.send},
		{"icr_list_devices", &client.devices}, {"icr_devices_get", &client.deviceGet},
		{"icr_devices_free", &client.devicesFree}, {"icr_close", &client.close},
	}
	for _, function := range functions {
		proc, err := dll.FindProc(function.name)
		if err != nil {
			return nil, err
		}
		*function.into = proc
	}
	loaded = true
	shared.path = bridgePath
	shared.client = client
	return client, nil
}

func check(code uintptr) error {
	if code == 0 {
		return nil
	}
	return syscall.Errno(code)
}

// Receive returns the next batch from the kernel. A timeout is in milliseconds.
func (c *Client) Receive(timeout uint32) ([]Input, error) {
	var batch uintptr
	var count uint32
	code, _, _ := c.receive.Call(uintptr(timeout), uintptr(unsafe.Pointer(&batch)), uintptr(unsafe.Pointer(&count)))
	if err := check(code); err != nil {
		return nil, err
	}
	if batch != 0 {
		defer c.batchFree.Call(batch)
	}
	result := make([]Input, count)
	for i := range result {
		var wire wireInput
		code, _, _ := c.batchGet.Call(batch, uintptr(i), uintptr(unsafe.Pointer(&wire)))
		if err := check(code); err != nil {
			return nil, err
		}
		result[i].Device = wire.device
		switch wire.device.Type {
		case Keyboard:
			result[i].Keyboard = *(*KeyboardPacket)(unsafe.Pointer(&wire.packet))
		case Mouse:
			result[i].Mouse = *(*MousePacket)(unsafe.Pointer(&wire.packet))
		default:
			return nil, fmt.Errorf("unexpected READ device type %d", wire.device.Type)
		}
	}
	return result, nil
}

// Send queues one input for the selected device endpoint.
func (c *Client) Send(input Input) error {
	wire := wireInput{device: input.Device}
	switch input.Device.Type {
	case Keyboard:
		*(*KeyboardPacket)(unsafe.Pointer(&wire.packet)) = input.Keyboard
	case Mouse:
		*(*MousePacket)(unsafe.Pointer(&wire.packet)) = input.Mouse
	default:
		return syscall.Errno(87)
	}
	code, _, _ := c.send.Call(uintptr(unsafe.Pointer(&wire)))
	runtime.KeepAlive(&wire)
	return check(code)
}

// ListDevices returns the driver’s currently observed endpoints.
func (c *Client) ListDevices() ([]DeviceID, error) {
	var devices uintptr
	var count uint32
	code, _, _ := c.devices.Call(uintptr(unsafe.Pointer(&devices)), uintptr(unsafe.Pointer(&count)))
	if err := check(code); err != nil {
		return nil, err
	}
	if devices != 0 {
		defer c.devicesFree.Call(devices)
	}
	result := make([]DeviceID, count)
	for i := range result {
		code, _, _ := c.deviceGet.Call(devices, uintptr(i), uintptr(unsafe.Pointer(&result[i])))
		if err := check(code); err != nil {
			return nil, err
		}
	}
	return result, nil
}

// Close releases this process’s capture and cancels a pending receive.
func (c *Client) Close() error {
	code, _, _ := c.close.Call()
	return check(code)
}
