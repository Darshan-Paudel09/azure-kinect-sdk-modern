# Copyright (c) Microsoft Corporation. All rights reserved.
# Licensed under the MIT License.
#
# Modernized build: libjpeg-turbo 3.x refuses to be pulled in with add_subdirectory(),
# so it is configured, built and installed into the build tree at configure time and
# then exposed as an imported static library.

if (NOT TARGET turbojpeg-static)
    set(LJT_SRC     ${CMAKE_CURRENT_SOURCE_DIR}/src)
    set(LJT_BUILD   ${CMAKE_CURRENT_BINARY_DIR}/build)
    set(LJT_INSTALL ${CMAKE_CURRENT_BINARY_DIR}/install)

    # SIMD needs the NASM (or Yasm) assembler. Without it the library still works but
    # decodes several times slower, so say so loudly instead of with a quiet warning.
    find_program(K4A_NASM NAMES nasm yasm)
    if (K4A_NASM)
        set(LJT_SIMD ON)
        set(LJT_NASM_ARG -DCMAKE_ASM_NASM_COMPILER=${K4A_NASM})
        message(STATUS "libjpeg-turbo: SIMD enabled (assembler: ${K4A_NASM})")
    else()
        set(LJT_SIMD OFF)
        set(LJT_NASM_ARG "")
        message(WARNING "libjpeg-turbo: NASM not found, building WITHOUT SIMD. "
                        "JPEG decoding (playback, viewer) will be several times slower. "
                        "Put nasm.exe on PATH or pass -DK4A_NASM=<path> and reconfigure.")
    endif()
    set(K4A_LIBJPEG_TURBO_SIMD ${LJT_SIMD} CACHE INTERNAL "libjpeg-turbo built with SIMD")

    if ("${CMAKE_C_COMPILER_ID}" STREQUAL "MSVC")
        set(LJT_LIB ${LJT_INSTALL}/lib/turbojpeg-static.lib)
    else()
        set(LJT_LIB ${LJT_INSTALL}/lib/libturbojpeg.a)
    endif()

    if (NOT EXISTS ${LJT_LIB} OR NOT "${K4A_LJT_BUILT_SIMD}" STREQUAL "${LJT_SIMD}")
        message(STATUS "libjpeg-turbo: configuring and building (one-time step)")
        execute_process(
            COMMAND ${CMAKE_COMMAND} -S ${LJT_SRC} -B ${LJT_BUILD} -G ${CMAKE_GENERATOR}
                -DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}
                -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
                -DCMAKE_AR=${CMAKE_AR} -DCMAKE_RANLIB=${CMAKE_RANLIB}
                -DCMAKE_BUILD_TYPE=Release
                -DCMAKE_C_FLAGS=${CMAKE_C_FLAGS}
                -DCMAKE_INSTALL_PREFIX=${LJT_INSTALL}
                -DCMAKE_INSTALL_LIBDIR=lib
                -DCMAKE_POSITION_INDEPENDENT_CODE=ON
                -DENABLE_SHARED=OFF -DENABLE_STATIC=ON
                -DWITH_TURBOJPEG=ON -DWITH_JAVA=OFF -DWITH_TOOLS=OFF -DWITH_TESTS=OFF
                -DWITH_SIMD=${LJT_SIMD} ${LJT_NASM_ARG}
            RESULT_VARIABLE LJT_RESULT OUTPUT_VARIABLE LJT_OUT ERROR_VARIABLE LJT_OUT)
        if (LJT_RESULT)
            message(FATAL_ERROR "libjpeg-turbo configure failed:\n${LJT_OUT}")
        endif()
        execute_process(
            COMMAND ${CMAKE_COMMAND} --build ${LJT_BUILD} --target install
            RESULT_VARIABLE LJT_RESULT OUTPUT_VARIABLE LJT_OUT ERROR_VARIABLE LJT_OUT)
        if (LJT_RESULT)
            message(FATAL_ERROR "libjpeg-turbo build failed:\n${LJT_OUT}")
        endif()
        set(K4A_LJT_BUILT_SIMD ${LJT_SIMD} CACHE INTERNAL "")
    endif()

    add_library(turbojpeg-static STATIC IMPORTED GLOBAL)
    set_target_properties(turbojpeg-static PROPERTIES
        IMPORTED_LOCATION ${LJT_LIB}
        INTERFACE_INCLUDE_DIRECTORIES ${LJT_INSTALL}/include)
else()
    message(STATUS "turbojpeg is already a target. Skipping adding it twice")
endif()

add_library(libjpeg-turbo::libjpeg-turbo ALIAS turbojpeg-static)
