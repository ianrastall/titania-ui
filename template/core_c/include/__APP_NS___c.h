#ifndef __APP_MACRO___C_H
#define __APP_MACRO___C_H

/* __APP_NAME__ C ABI. Strings are UTF-8. Every function returns a status and never throws. */

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#if defined(__APP_MACRO___C_BUILD)
#define __APP_MACRO___API __declspec(dllexport)
#else
#define __APP_MACRO___API __declspec(dllimport)
#endif
#define __APP_MACRO___CALL __cdecl
#else
#define __APP_MACRO___API __attribute__((visibility("default")))
#define __APP_MACRO___CALL
#endif

#ifdef __cplusplus
#define __APP_MACRO___NOEXCEPT noexcept
extern "C" {
#else
#define __APP_MACRO___NOEXCEPT
#endif

/* Status codes never change meaning. */
typedef int32_t __APP_NS___status;
enum {
    __APP_MACRO___OK = 0,
    __APP_MACRO___INVALID_ARGUMENT = 1,
    __APP_MACRO___BUFFER_TOO_SMALL = 2,
    __APP_MACRO___INTERNAL_ERROR = 3
};

/* Increases with every incompatible change to this header. */
__APP_MACRO___API __APP_NS___status __APP_MACRO___CALL __APP_NS___get_abi_version(uint32_t* version) __APP_MACRO___NOEXCEPT;

/* required receives the byte count including the NUL. Pass NULL and zero to query it. */
__APP_MACRO___API __APP_NS___status __APP_MACRO___CALL __APP_NS___get_version(char* buffer, size_t capacity, size_t* required) __APP_MACRO___NOEXCEPT;

/* The UTF-8 message for the most recent failed call on this thread, or an empty string.
   Valid until the next call on this thread. */
__APP_MACRO___API const char* __APP_MACRO___CALL __APP_NS___last_error(void) __APP_MACRO___NOEXCEPT;

#ifdef __cplusplus
}
#endif

#endif
