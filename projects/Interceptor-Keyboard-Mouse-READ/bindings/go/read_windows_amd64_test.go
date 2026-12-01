//go:build windows && amd64

package interceptorread

import (
	"errors"
	"os"
	"syscall"
	"testing"
	"unsafe"
)

func TestWireLayout(t *testing.T) {
	if unsafe.Sizeof(DeviceID{}) != 12 || unsafe.Sizeof(wireInput{}) != 36 ||
		unsafe.Sizeof(KeyboardPacket{}) != 12 || unsafe.Sizeof(MousePacket{}) != 24 {
		t.Fatal("wrong C ABI layout")
	}
}

func TestBridge(t *testing.T) {
	bridgePath := os.Getenv("INTERCEPTOR_READ_BRIDGE_TEST_DLL")
	if bridgePath == "" {
		t.Skip("set INTERCEPTOR_READ_BRIDGE_TEST_DLL to run the bridge test")
	}
	client, err := Open(bridgePath)
	if err != nil {
		t.Fatal(err)
	}
	defer func() {
		if err := client.Close(); err != nil {
			t.Error(err)
		}
	}()
	devices, err := client.ListDevices()
	if os.Getenv("INTERCEPTOR_READ_BRIDGE_TEST_FIXTURE") == "" {
		if !errors.Is(err, syscall.Errno(2)) {
			t.Fatalf("expected Windows 2 on a host without the driver, got %v", err)
		}
		if _, err := client.Receive(0); !errors.Is(err, syscall.Errno(2)) {
			t.Fatalf("expected Windows 2 from receive, got %v", err)
		}
		return
	}

	if err != nil || len(devices) != 2 || devices[0].Endpoint != 31 || devices[1].Type != Mouse {
		t.Fatalf("unexpected devices: %+v, %v", devices, err)
	}
	if batch, err := client.Receive(0); err != nil || len(batch) != 0 {
		t.Fatalf("expected an empty batch: %v, %v", batch, err)
	}
	batch, err := client.Receive(250)
	if err != nil || len(batch) != 2 {
		t.Fatalf("expected two input packets: %v, %v", batch, err)
	}
	key, mouse := batch[0], batch[1]
	if key.Keyboard.ExtraInformation != 0xfedcba98 || mouse.Mouse.X != -8192 || mouse.Mouse.ButtonData != 0xff88 {
		t.Fatal("keyboard or mouse field changed during conversion")
	}
	key.Device.Endpoint = 99
	key.Keyboard.MakeCode = 60
	mouse.Mouse.X = -1
	if err := client.Send(key); err != nil {
		t.Fatal(err)
	}
	if err := client.Send(mouse); err != nil {
		t.Fatal(err)
	}
}
