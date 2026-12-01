# frozen_string_literal: true

require "fiddle"

module InterceptorRead
  INFINITE = 0xffff_ffff
  KEYBOARD = 1
  MOUSE = 2

  DeviceId = Struct.new(:endpoint, :type, :unit_id, keyword_init: true)
  KeyboardPacket = Struct.new(:unit_id, :make_code, :flags, :reserved, :extra_information, keyword_init: true)
  MousePacket = Struct.new(:unit_id, :flags, :button_flags, :button_data, :raw_buttons, :x, :y, :extra_information, keyword_init: true)
  Input = Struct.new(:device, :packet, keyword_init: true)

  class WindowsError < StandardError
    attr_reader :code

    def initialize(code)
      @code = code
      super("Interceptor READ Windows error #{code}")
    end
  end

  class Client
    DEVICE = "L<L<S<S<"
    KEYBOARD_PACKET = "S<S<S<S<L<"
    MOUSE_PACKET = "S<S<S<S<L<l<l<L<"

    def initialize(bridge_path = File.join(__dir__, "interceptor_read", "InterceptorReadC.dll"))
      unless RUBY_PLATFORM.match?(/(?:x64|x86_64)-(?:mingw|mswin)/)
        raise NotImplementedError, "Interceptor READ requires Windows x64 Ruby"
      end
      @library = Fiddle.dlopen(File.realpath(bridge_path))
      int = Fiddle::TYPE_INT
      ptr = Fiddle::TYPE_VOIDP
      void = Fiddle::TYPE_VOID

      abi_version = bind("icr_abi_version", [], int)
      raise LoadError, "Unsupported READ bridge ABI" unless abi_version.call == 1

      @receive = bind("icr_receive", [int, ptr, ptr], int)
      @get_input = bind("icr_batch_get", [ptr, int, ptr], int)
      @free_batch = bind("icr_batch_free", [ptr], void)
      @send = bind("icr_send", [ptr], int)
      @devices = bind("icr_list_devices", [ptr, ptr], int)
      @get_device = bind("icr_devices_get", [ptr, int, ptr], int)
      @free_devices = bind("icr_devices_free", [ptr], void)
      @close = bind("icr_close", [], int)
    end

    def receive(timeout = INFINITE)
      timeout = Integer(timeout)
      raise RangeError, "Timeout must fit an unsigned 32-bit integer" unless (0..INFINITE).cover?(timeout)

      signed_timeout = timeout < 0x8000_0000 ? timeout : timeout - 0x1_0000_0000
      collect(@receive, @get_input, @free_batch, 36, signed_timeout) do |record|
        device = decode_device(record)
        packet = case device.type
                 when KEYBOARD
                   unit, code, flags, reserved, extra = record.byteslice(12, 12).unpack(KEYBOARD_PACKET)
                   KeyboardPacket.new(unit_id: unit, make_code: code, flags: flags,
                                      reserved: reserved, extra_information: extra)
                 when MOUSE
                   unit, flags, buttons, data, raw, x, y, extra = record.byteslice(12, 24).unpack(MOUSE_PACKET)
                   MousePacket.new(unit_id: unit, flags: flags, button_flags: buttons,
                                   button_data: data, raw_buttons: raw, x: x, y: y, extra_information: extra)
                 end
        Input.new(device: device, packet: packet)
      end
    end

    def send(input)
      device = input.device
      packet = input.packet
      header = [device.endpoint, device.type, device.unit_id, 0].pack(DEVICE)
      payload = if device.type == KEYBOARD && packet.is_a?(KeyboardPacket)
                  [packet.unit_id, packet.make_code, packet.flags, packet.reserved, packet.extra_information].pack(KEYBOARD_PACKET)
                elsif device.type == MOUSE && packet.is_a?(MousePacket)
                  [packet.unit_id, packet.flags, packet.button_flags, packet.button_data, packet.raw_buttons,
                   packet.x, packet.y, packet.extra_information].pack(MOUSE_PACKET)
                else
                  raise ArgumentError, "The packet type must match its READ device"
                end
      bytes = (header + payload).ljust(36, "\0")
      check(@send.call(Fiddle::Pointer[bytes]))
    end

    def list_devices
      collect(@devices, @get_device, @free_devices, 12) { |record| decode_device(record) }
    end

    def close
      check(@close.call)
    end

    private

    def bind(name, arguments, result)
      Fiddle::Function.new(@library[name], arguments, result)
    end

    def collect(open, get, release, size, *args)
      handle = Fiddle::Pointer.malloc(8, Fiddle::RUBY_FREE)
      count = Fiddle::Pointer.malloc(4, Fiddle::RUBY_FREE)
      check(open.call(*args, handle, count))
      pointer = handle[0, 8].unpack1("Q<")
      record = Fiddle::Pointer.malloc(size, Fiddle::RUBY_FREE)
      begin
        Array.new(count[0, 4].unpack1("L<")) do |index|
          check(get.call(pointer, index, record))
          yield record[0, size]
        end
      ensure
        release.call(pointer) unless pointer.zero?
      end
    end

    def decode_device(record)
      endpoint, type, unit = record.unpack(DEVICE)
      raise IOError, "Unknown READ device type #{type}" unless [KEYBOARD, MOUSE].include?(type)

      DeviceId.new(endpoint: endpoint, type: type, unit_id: unit)
    end

    def check(code)
      raise WindowsError, (code & 0xffff_ffff) unless code.zero?
    end
  end
end
