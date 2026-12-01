<?php

declare(strict_types=1);

namespace TitanCSA\InterceptorRead;

use FFI;
use FFI\CData;
use InvalidArgumentException;
use RuntimeException;

enum DeviceType: int
{
    case Keyboard = 1;
    case Mouse = 2;
}

final class DeviceId
{
    public function __construct(
        public int $endpoint,
        public DeviceType $type,
        public int $unitId,
    ) {}
}

final class KeyboardPacket
{
    public function __construct(
        public int $unitId,
        public int $makeCode,
        public int $flags = 0,
        public int $extraInformation = 0,
        public int $reserved = 0,
    ) {}
}

final class MousePacket
{
    public function __construct(
        public int $unitId,
        public int $flags = 0,
        public int $buttonFlags = 0,
        public int $buttonData = 0,
        public int $rawButtons = 0,
        public int $x = 0,
        public int $y = 0,
        public int $extraInformation = 0,
    ) {}
}

final class Input
{
    public function __construct(
        public DeviceId $device,
        public KeyboardPacket|MousePacket $packet,
    ) {}
}

final class Client
{
    public const INFINITE = 0xFFFFFFFF;

    private FFI $api;

    public function __construct(?string $bridgePath = null)
    {
        if (PHP_OS_FAMILY !== 'Windows' || PHP_INT_SIZE !== 8 ||
            !in_array(strtolower(php_uname('m')), ['amd64', 'x86_64'], true)) {
            throw new RuntimeException('Interceptor Keyboard Mouse READ requires Windows x64 PHP.');
        }
        if (!extension_loaded('FFI')) {
            throw new RuntimeException('Enable the PHP FFI extension to load the READ bridge.');
        }
        $library = realpath($bridgePath ?? __DIR__ . '/../native/InterceptorReadC.dll');
        if ($library === false) {
            throw new RuntimeException('Could not find InterceptorReadC.dll.');
        }
        $declarations = file_get_contents(__DIR__ . '/../native/ffi.h');
        if ($declarations === false) {
            throw new RuntimeException('Could not read the READ bridge declarations.');
        }
        $this->api = FFI::cdef($declarations, $library);
        if ($this->api->icr_abi_version() !== 1 ||
            FFI::sizeof($this->api->new('icr_input')) !== 36 ||
            FFI::sizeof($this->api->new('icr_device_id')) !== 12) {
            throw new RuntimeException('Unsupported Interceptor READ bridge ABI.');
        }
    }

    /** @return list<Input> */
    public function receive(int $timeoutMilliseconds = self::INFINITE): array
    {
        if ($timeoutMilliseconds < 0 || $timeoutMilliseconds > self::INFINITE) {
            throw new InvalidArgumentException('Timeout must fit an unsigned 32-bit integer.');
        }
        $batch = $this->api->new('icr_batch *');
        $count = $this->api->new('uint32_t');
        self::check($this->api->icr_receive($timeoutMilliseconds, FFI::addr($batch), FFI::addr($count)));
        try {
            $result = [];
            $native = $this->api->new('icr_input');
            for ($i = 0; $i < $count->cdata; ++$i) {
                self::check($this->api->icr_batch_get($batch, $i, FFI::addr($native)));
                $device = self::deviceId($native->device);
                if ($device->type === DeviceType::Keyboard) {
                    $p = $native->packet->keyboard;
                    $packet = new KeyboardPacket($p->unit_id, $p->make_code, $p->flags, $p->extra_information, $p->reserved);
                } else {
                    $p = $native->packet->mouse;
                    $packet = new MousePacket($p->unit_id, $p->flags, $p->button_flags, $p->button_data,
                        $p->raw_buttons, $p->x, $p->y, $p->extra_information);
                }
                $result[] = new Input($device, $packet);
            }
            return $result;
        } finally {
            if (!FFI::isNull($batch)) {
                $this->api->icr_batch_free($batch);
            }
        }
    }

    public function send(Input $input): void
    {
        $native = $this->api->new('icr_input');
        $native->device->endpoint = $input->device->endpoint;
        $native->device->type = $input->device->type->value;
        $native->device->unit_id = $input->device->unitId;
        $packet = $input->packet;
        if ($packet instanceof KeyboardPacket && $input->device->type === DeviceType::Keyboard) {
            $p = $native->packet->keyboard;
            $p->unit_id = $packet->unitId;
            $p->make_code = $packet->makeCode;
            $p->flags = $packet->flags;
            $p->reserved = $packet->reserved;
            $p->extra_information = $packet->extraInformation;
        } elseif ($packet instanceof MousePacket && $input->device->type === DeviceType::Mouse) {
            $p = $native->packet->mouse;
            $p->unit_id = $packet->unitId;
            $p->flags = $packet->flags;
            $p->button_flags = $packet->buttonFlags;
            $p->button_data = $packet->buttonData;
            $p->raw_buttons = $packet->rawButtons;
            $p->x = $packet->x;
            $p->y = $packet->y;
            $p->extra_information = $packet->extraInformation;
        } else {
            throw new InvalidArgumentException('The packet type must match its READ device.');
        }
        self::check($this->api->icr_send(FFI::addr($native)));
    }

    /** @return list<DeviceId> */
    public function listDevices(): array
    {
        $devices = $this->api->new('icr_devices *');
        $count = $this->api->new('uint32_t');
        self::check($this->api->icr_list_devices(FFI::addr($devices), FFI::addr($count)));
        try {
            $result = [];
            $native = $this->api->new('icr_device_id');
            for ($i = 0; $i < $count->cdata; ++$i) {
                self::check($this->api->icr_devices_get($devices, $i, FFI::addr($native)));
                $result[] = self::deviceId($native);
            }
            return $result;
        } finally {
            if (!FFI::isNull($devices)) {
                $this->api->icr_devices_free($devices);
            }
        }
    }

    public function close(): void
    {
        self::check($this->api->icr_close());
    }

    private static function deviceId(CData $device): DeviceId
    {
        return new DeviceId($device->endpoint, DeviceType::from($device->type), $device->unit_id);
    }

    private static function check(int $code): void
    {
        if ($code !== 0) {
            throw new RuntimeException("Interceptor Keyboard Mouse READ returned Windows error {$code}.", $code);
        }
    }
}
