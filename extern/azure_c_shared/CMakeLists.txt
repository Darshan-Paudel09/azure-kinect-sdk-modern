# Copyright (c) Microsoft Corporation. All rights reserved.
# Licensed under the MIT License.

if (NOT TARGET aziotsharedutil)
    if (MSVC)
        SET(use_http OFF CACHE BOOL "" FORCE)
        SET(use_wsio OFF CACHE BOOL "" FORCE)
        SET(use_cppunittest OFF CACHE BOOL "" FORCE)
        SET(skip_samples ON CACHE BOOL "" FORCE)

        # By default, CMake turns on /W3 for all MSVC builds.
        # azure_c_shared_utility's CMakeLists.txt will then append /W4 to the
        # CMAKE_CXX_FLAGS and CMAKE_C_FLAGS this causes a warning from cl.exe. To
        # prevent this warning, we will remove /W3 from the CMAKE_CXX_FLAGS and
        # CMAKE_C_FLAGS before adding the azure_c_shared_utiltiy sub directory
        string(REGEX REPLACE " /W3" "" CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
        string(REGEX REPLACE " /W3" "" CMAKE_C_FLAGS "${CMAKE_C_FLAGS}")

        add_subdirectory(src EXCLUDE_FROM_ALL)

        target_include_directories(aziotsharedutil PUBLIC $<BUILD_INTERFACE:${MACRO_UTILS_INC_FOLDER}>)
        target_include_directories(aziotsharedutil PUBLIC $<BUILD_INTERFACE:${UMOCK_C_INC_FOLDER}>)
    else()
        # Modernized build (Clang/GCC on Windows or Linux): the library's own build files assume
        # "not MSVC" means Linux and pull in sockets, TLS and HTTP code the SDK never calls.
        # The SDK only uses threads, locks, condition variables, the tick counter, environment
        # variables and reference counting, so build exactly those.
        set(AZ ${CMAKE_CURRENT_SOURCE_DIR}/src)
        if (WIN32)
            set(AZ_PLATFORM_SOURCES
                ${AZ}/adapters/threadapi_win32.c
                ${AZ}/adapters/lock_win32.c
                ${AZ}/adapters/condition_win32.c
                ${AZ}/adapters/tickcounter_win32.c)
            set(AZ_PAL ${AZ}/pal/windows)
        else()
            set(AZ_PLATFORM_SOURCES
                ${AZ}/adapters/threadapi_pthreads.c
                ${AZ}/adapters/lock_pthreads.c
                ${AZ}/adapters/condition_pthreads.c
                ${AZ}/adapters/tickcounter_linux.c)
            set(AZ_PAL ${AZ}/pal/linux)
        endif()
        add_library(aziotsharedutil STATIC
            ${AZ_PLATFORM_SOURCES}
            ${AZ}/adapters/envvariable.c
            ${AZ}/src/xlogging.c
            ${AZ}/src/consolelogger.c
            ${AZ}/src/gballoc.c)
        target_include_directories(aziotsharedutil PUBLIC
            ${AZ}/inc
            ${AZ}/deps/azure-macro-utils-c/inc
            ${AZ}/deps/umock-c/inc
            ${AZ_PAL})
        target_compile_options(aziotsharedutil PRIVATE -w)
        if (NOT WIN32)
            target_link_libraries(aziotsharedutil PUBLIC pthread)
        endif()
    endif()
else()
    message(STATUS "aziotsharedutil is already a target. Skipping adding it twice")
endif()

add_library(azure::aziotsharedutil ALIAS aziotsharedutil)
