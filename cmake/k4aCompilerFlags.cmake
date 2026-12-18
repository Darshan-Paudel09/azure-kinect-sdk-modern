# Copyright (c) Microsoft Corporation. All rights reserved.
# Licensed under the MIT License.

if (NOT ("${CMAKE_C_COMPILER_ID}" STREQUAL "${CMAKE_CXX_COMPILER_ID}"))
    message(FATAL_ERROR "C compiler (${CMAKE_C_COMPILER_ID}) does not match C++ compiler (${CMAKE_CXX_COMPILER_ID})")
endif()

# Modernized build: warnings stay on, but they only stop the build when asked.
# The original used -Weverything -Werror, which fails on every new compiler release
# because each release adds warnings that did not exist when the code was written.
option(K4A_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" OFF)

if ("${CMAKE_C_COMPILER_ID}" STREQUAL "Clang")
    set(CLANG_ALL_WARNINGS "-Wall" "-Wextra")
    list(APPEND CLANG_ALL_WARNINGS "-Wno-missing-field-initializers") # Allow c structs without all fields initialized
    list(APPEND CLANG_ALL_WARNINGS "-Wno-unused-parameter")
    list(APPEND CLANG_ALL_WARNINGS "-Wno-inconsistent-dllimport")     # azure-c-shared-utility redeclares strcpy_s & co.
    list(APPEND CLANG_ALL_WARNINGS "-Wno-unknown-pragmas")            # MSVC-only #pragma warning(...)
    add_compile_options(${CLANG_ALL_WARNINGS})
    if (K4A_WARNINGS_AS_ERRORS)
        add_compile_options("-Werror")
    endif()

    # Windows exploit mitigations. ASLR, high-entropy ASLR and DEP are on by default with
    # lld; Control Flow Guard has to be requested. The official 1.4.2 binaries shipped without it.
    # It needs runtime support code from the C runtime (present in MSVC and llvm-mingw, missing
    # from the mingw-w64 runtime bundled with Zig 0.17: link fails on __guard_dispatch_icall_dummy),
    # so it is opt-in.
    option(K4A_CONTROL_FLOW_GUARD "Build with Windows Control Flow Guard" OFF)
    if (WIN32 AND K4A_CONTROL_FLOW_GUARD)
        add_compile_options("-mguard=cf")
        add_link_options("-mguard=cf")
    endif()
elseif ("${CMAKE_C_COMPILER_ID}" STREQUAL "GNU")
    set(GNU_ALL_WARNINGS "-Wall" "-Wextra")
    list(APPEND GNU_ALL_WARNINGS "-Wno-missing-field-initializers") # Allow c structs without all fields initialized
    set(GNU_WARNINGS_AS_ERRORS "-Werror")
    add_compile_options(${GNU_ALL_WARNINGS})
    add_compile_options(${GNU_WARNINGS_AS_ERRORS})
elseif ("${CMAKE_C_COMPILER_ID}" STREQUAL "MSVC")
    set(MSVC_ALL_WARNINGS "/W4" "/wd4200") #Note: allow zero length arrays
    set(MSVC_WARNINGS_AS_ERRORS "/WX")
    string(REGEX REPLACE " /W[0-4]" "" CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
    string(REGEX REPLACE " /W[0-4]" "" CMAKE_C_FLAGS "${CMAKE_C_FLAGS}")
    add_compile_options(${MSVC_ALL_WARNINGS})
    add_compile_options(${MSVC_WARNINGS_AS_ERRORS})
else()
    message(FATAL_ERROR "Unknown C++ compiler: ${CMAKE_CXX_COMPILER_ID}")
endif()
