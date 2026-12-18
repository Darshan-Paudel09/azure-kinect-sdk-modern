# Copyright (c) Microsoft Corporation. All rights reserved.
# Licensed under the MIT License.
#
# Provides the target k4a::pathcch (PathCchRemoveFileSpec and friends).
# The Microsoft toolchain ships pathcch.lib. mingw-w64 based toolchains do not, so an
# import library for the Windows API set DLL is generated from a two-line .def file.

if (NOT TARGET k4a::pathcch)
    if (MSVC)
        add_library(k4a_pathcch INTERFACE)
        target_link_libraries(k4a_pathcch INTERFACE pathcch.lib)
    else()
        if (NOT CMAKE_DLLTOOL)
            find_program(CMAKE_DLLTOOL NAMES dlltool llvm-dlltool)
        endif()
        if (NOT CMAKE_DLLTOOL)
            message(FATAL_ERROR "dlltool is needed to create the pathcch import library. Pass -DCMAKE_DLLTOOL=<path>.")
        endif()
        set(PATHCCH_DIR ${CMAKE_BINARY_DIR}/pathcch)
        set(PATHCCH_LIB ${PATHCCH_DIR}/libk4a_pathcch.a)
        if (NOT EXISTS ${PATHCCH_LIB})
            file(WRITE ${PATHCCH_DIR}/pathcch.def
                 "LIBRARY api-ms-win-core-path-l1-1-0.dll\nEXPORTS\nPathCchRemoveFileSpec\n")
            execute_process(
                COMMAND ${CMAKE_DLLTOOL} -m i386:x86-64 -d ${PATHCCH_DIR}/pathcch.def -l ${PATHCCH_LIB}
                RESULT_VARIABLE PATHCCH_RESULT OUTPUT_VARIABLE PATHCCH_OUT ERROR_VARIABLE PATHCCH_OUT)
            if (PATHCCH_RESULT)
                message(FATAL_ERROR "Creating the pathcch import library failed:\n${PATHCCH_OUT}")
            endif()
        endif()
        add_library(k4a_pathcch INTERFACE)
        target_link_libraries(k4a_pathcch INTERFACE ${PATHCCH_LIB})
    endif()
    add_library(k4a::pathcch ALIAS k4a_pathcch)
endif()
