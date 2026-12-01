#ifndef TITANCSA_INTERCEPTOR_READ_C_H
#define TITANCSA_INTERCEPTOR_READ_C_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#ifdef INTERCEPTOR_READ_C_EXPORTS
#define ICR_API __declspec(dllexport)
#else
#define ICR_API __declspec(dllimport)
#endif

#define ICR_ABI_VERSION 1u
#define ICR_TIMEOUT_INFINITE UINT32_MAX

#define ICR_KEYBOARD 1u
#define ICR_MOUSE 2u

typedef struct icr_device_id {
    uint32_t endpoint;
    uint32_t type;
    uint16_t unit_id;
    uint16_t reserved;
} icr_device_id;

typedef struct icr_keyboard_packet {
    uint16_t unit_id;
    uint16_t make_code;
    uint16_t flags;
    uint16_t reserved;
    uint32_t extra_information;
} icr_keyboard_packet;

typedef struct icr_mouse_packet {
    uint16_t unit_id;
    uint16_t flags;
    uint16_t button_flags;
    uint16_t button_data;
    uint32_t raw_buttons;
    int32_t x;
    int32_t y;
    uint32_t extra_information;
} icr_mouse_packet;

typedef struct icr_input {
    icr_device_id device;
    union {
        icr_keyboard_packet keyboard;
        icr_mouse_packet mouse;
    } packet;
} icr_input;

typedef struct icr_batch icr_batch;
typedef struct icr_devices icr_devices;

ICR_API uint32_t icr_abi_version(void);

/* Operations return zero on success or a Windows error code.
   A successful empty result has count zero and a null handle.
   Each non-null handle is independent and must be released once. */
ICR_API uint32_t icr_receive(uint32_t timeout_ms, icr_batch** batch, uint32_t* count);
ICR_API uint32_t icr_batch_get(const icr_batch* batch, uint32_t index, icr_input* input);
ICR_API void icr_batch_free(icr_batch* batch);
ICR_API uint32_t icr_send(const icr_input* input);
ICR_API uint32_t icr_list_devices(icr_devices** devices, uint32_t* count);
ICR_API uint32_t icr_devices_get(const icr_devices* devices, uint32_t index, icr_device_id* device);
ICR_API void icr_devices_free(icr_devices* devices);
ICR_API uint32_t icr_close(void);

#undef ICR_API

#ifdef __cplusplus
}
#endif

#endif
