export const INFINITE: 4294967295;
export const DeviceType: Readonly<{ Keyboard: 1; Mouse: 2 }>;

export interface DeviceId {
    endpoint: number;
    type: 1 | 2;
    unit_id: number;
}

export interface KeyboardPacket {
    unit_id: number;
    make_code: number;
    flags: number;
    reserved: number;
    extra_information: number;
}

export interface MousePacket {
    unit_id: number;
    flags: number;
    button_flags: number;
    button_data: number;
    raw_buttons: number;
    x: number;
    y: number;
    extra_information: number;
}

export type Input =
    | { device: DeviceId & { type: 1 }; keyboard: KeyboardPacket }
    | { device: DeviceId & { type: 2 }; mouse: MousePacket };

export function receive(timeout?: number): Promise<Input[]>;
export function send(input: Input): void;
export function listDevices(): DeviceId[];
export function close(): void;
