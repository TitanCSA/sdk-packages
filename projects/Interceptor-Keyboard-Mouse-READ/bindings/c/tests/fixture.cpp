#include "InterceptorReadC.h"
#include <new>

struct icr_batch {};
struct icr_devices {};

uint32_t icr_abi_version() { return ICR_ABI_VERSION; }
uint32_t icr_receive(uint32_t timeout, icr_batch** batch, uint32_t* count) {
    *batch = timeout ? new (std::nothrow) icr_batch{} : nullptr;
    *count = *batch ? 2 : 0;
    return timeout && !*batch ? 14 : 0;
}
uint32_t icr_batch_get(const icr_batch* batch, uint32_t index, icr_input* input) {
    if (!batch || index > 1 || !input) return 87;
    *input = {};
    if (index == 0) {
        input->device = {31, ICR_KEYBOARD, 7, 0};
        input->packet.keyboard = {7, 59, 1, 0, 0xfedcba98u};
    } else {
        input->device = {42, ICR_MOUSE, 8, 0};
        input->packet.mouse = {8, 0, 0x400, 0xff88, 0, -8192, 4096, 0xaabbccddu};
    }
    return 0;
}
void icr_batch_free(icr_batch* batch) { delete batch; }
uint32_t icr_send(const icr_input* input) {
    if (!input || input->device.reserved) return 87;
    if (input->device.type == ICR_KEYBOARD) {
        const auto& key = input->packet.keyboard;
        return input->device.endpoint == 99 && key.make_code == 60 &&
            key.extra_information == 0xfedcba98u ? 0 : 13;
    }
    const auto& mouse = input->packet.mouse;
    return input->device.endpoint == 42 && mouse.x == -1 && mouse.y == 4096 &&
        mouse.button_data == 0xff88 && mouse.extra_information == 0xaabbccddu ? 0 : 13;
}
uint32_t icr_list_devices(icr_devices** devices, uint32_t* count) {
    *devices = new (std::nothrow) icr_devices{};
    *count = *devices ? 2 : 0;
    return *devices ? 0 : 14;
}
uint32_t icr_devices_get(const icr_devices* devices, uint32_t index, icr_device_id* device) {
    if (!devices || index > 1 || !device) return 87;
    *device = index == 0 ? icr_device_id{31, ICR_KEYBOARD, 7, 0} : icr_device_id{42, ICR_MOUSE, 8, 0};
    return 0;
}
void icr_devices_free(icr_devices* devices) { delete devices; }
uint32_t icr_close() { return 0; }
