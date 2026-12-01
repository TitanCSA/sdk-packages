#include "InterceptorReadC.h"
#include "InterceptorRead.h"

#include <memory>
#include <new>
#include <system_error>
#include <vector>

struct icr_batch {
    std::vector<InterceptorRead::Input> inputs;
};

struct icr_devices {
    std::vector<InterceptorRead::DeviceId> devices;
};

static_assert(sizeof(icr_device_id) == 12);
static_assert(sizeof(icr_keyboard_packet) == 12);
static_assert(sizeof(icr_mouse_packet) == 24);
static_assert(sizeof(icr_input) == 36);

namespace {

template <typename Operation>
uint32_t windows_error(Operation&& operation) noexcept
{
    try {
        operation();
        return ERROR_SUCCESS;
    } catch (const std::system_error& error) {
        const auto code = static_cast<uint32_t>(error.code().value());
        return code ? code : ERROR_GEN_FAILURE;
    } catch (const std::bad_alloc&) {
        return ERROR_OUTOFMEMORY;
    } catch (...) {
        return ERROR_GEN_FAILURE;
    }
}

icr_device_id export_device(const InterceptorRead::DeviceId& device)
{
    return {device.endpoint, static_cast<uint32_t>(device.type), device.unit_id, 0};
}

} // namespace

uint32_t icr_abi_version(void)
{
    return ICR_ABI_VERSION;
}

uint32_t icr_receive(uint32_t timeout_ms, icr_batch** batch, uint32_t* count)
{
    if (!batch || !count) {
        return ERROR_INVALID_PARAMETER;
    }
    *batch = nullptr;
    *count = 0;
    return windows_error([&] {
        auto result = std::make_unique<icr_batch>();
        result->inputs = InterceptorRead::Receive(timeout_ms);
        if (!result->inputs.empty()) {
            *count = static_cast<uint32_t>(result->inputs.size());
            *batch = result.release();
        }
    });
}

uint32_t icr_batch_get(const icr_batch* batch, uint32_t index, icr_input* input)
{
    if (!batch || !input || index >= batch->inputs.size()) {
        return ERROR_INVALID_PARAMETER;
    }
    auto& value = batch->inputs[index];
    *input = {};
    input->device = export_device(value.DeviceID);
    if (input->device.type == ICR_KEYBOARD) {
        auto& packet = value.packet.keyboard;
        input->packet.keyboard = {packet.unit_id, packet.make_code, packet.flags,
                                  packet.reserved, packet.extra_information};
    } else {
        auto& packet = value.packet.mouse;
        input->packet.mouse = {packet.unit_id, packet.flags, packet.button_flags, packet.button_data,
                               packet.raw_buttons, packet.x, packet.y, packet.extra_information};
    }
    return ERROR_SUCCESS;
}

void icr_batch_free(icr_batch* batch)
{
    delete batch;
}

uint32_t icr_send(const icr_input* input)
{
    if (!input || input->device.reserved ||
        (input->device.type != ICR_KEYBOARD && input->device.type != ICR_MOUSE)) {
        return ERROR_INVALID_PARAMETER;
    }
    return windows_error([&] {
        InterceptorRead::Input value{};
        auto& device = input->device;
        value.DeviceID = {device.endpoint, static_cast<InterceptorRead::DeviceType>(device.type), device.unit_id};
        if (device.type == ICR_KEYBOARD) {
            auto& packet = input->packet.keyboard;
            value.packet.keyboard = {packet.unit_id, packet.make_code, packet.flags,
                                     packet.reserved, packet.extra_information};
        } else {
            auto& packet = input->packet.mouse;
            value.packet.mouse = {packet.unit_id, packet.flags, packet.button_flags, packet.button_data,
                                  packet.raw_buttons, packet.x, packet.y, packet.extra_information};
        }
        InterceptorRead::Send(value);
    });
}

uint32_t icr_list_devices(icr_devices** devices, uint32_t* count)
{
    if (!devices || !count) {
        return ERROR_INVALID_PARAMETER;
    }
    *devices = nullptr;
    *count = 0;
    return windows_error([&] {
        auto result = std::make_unique<icr_devices>();
        result->devices = InterceptorRead::ListDevices();
        if (!result->devices.empty()) {
            *count = static_cast<uint32_t>(result->devices.size());
            *devices = result.release();
        }
    });
}

uint32_t icr_devices_get(const icr_devices* devices, uint32_t index, icr_device_id* device)
{
    if (!devices || !device || index >= devices->devices.size()) {
        return ERROR_INVALID_PARAMETER;
    }
    *device = export_device(devices->devices[index]);
    return ERROR_SUCCESS;
}

void icr_devices_free(icr_devices* devices)
{
    delete devices;
}

uint32_t icr_close(void)
{
    return windows_error([] { InterceptorRead::Close(); });
}
