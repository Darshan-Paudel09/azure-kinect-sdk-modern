/* config.h for building libusb 1.0.29 on Windows with Clang/GCC (mingw-w64 ABI).
 * Added for the modernized Azure Kinect SDK build; mirrors what libusb's own
 * configure script generates for a Windows target. */
#ifndef LIBUSB_CONFIG_WINDOWS_GNU_H
#define LIBUSB_CONFIG_WINDOWS_GNU_H
#define DEFAULT_VISIBILITY __attribute__((visibility("default")))
#define ENABLE_LOGGING 1
#define PLATFORM_WINDOWS 1
#define PRINTF_FORMAT(a, b) __attribute__((__format__(__printf__, a, b)))
#define HAVE_STRUCT_TIMESPEC 1
#define HAVE_SYS_TIME_H 1
#define HAVE_STRING_H 1
#endif
