#include <__APP_NS___c.h>

#include <stdio.h>
#include <string.h>

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "Line %d: %s (%s)\n", __LINE__, #condition, __APP_NS___last_error()); \
        return 1; \
    } \
} while (0)

int main(void)
{
    uint32_t abi_version = 0;
    size_t required = 0;
    char version[64] = "";

    CHECK(__APP_NS___get_abi_version(NULL) == __APP_MACRO___INVALID_ARGUMENT);
    CHECK(__APP_NS___last_error()[0] != '\0');
    CHECK(__APP_NS___get_abi_version(&abi_version) == __APP_MACRO___OK);
    CHECK(abi_version >= 1 && __APP_NS___last_error()[0] == '\0');

    CHECK(__APP_NS___get_version(NULL, 0, &required) == __APP_MACRO___OK);
    CHECK(required > 1 && required <= sizeof(version));
    CHECK(__APP_NS___get_version(version, required - 1, &required) == __APP_MACRO___BUFFER_TOO_SMALL);
    CHECK(version[0] == '\0' && __APP_NS___last_error()[0] != '\0');
    CHECK(__APP_NS___get_version(version, required, &required) == __APP_MACRO___OK);
    CHECK(strlen(version) + 1 == required && __APP_NS___last_error()[0] == '\0');
    return 0;
}
