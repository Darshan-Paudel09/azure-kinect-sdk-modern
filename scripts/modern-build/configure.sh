#!/bin/bash
# usage: cfg.sh <source-dir> <build-dir> [extra cmake args]
T="${K4A_TOOLCHAIN:?set K4A_TOOLCHAIN to your toolchain folder (see docs/MODERNIZATION.md)}"
SRC="$1"; BLD="$2"; shift 2
"$T/Scripts/cmake.exe" -S "$SRC" -B "$BLD" -G Ninja -DCMAKE_MAKE_PROGRAM="$T/Scripts/ninja.exe" \
  -DCMAKE_C_COMPILER="$T/wrap/zig-cc.cmd" -DCMAKE_CXX_COMPILER="$T/wrap/zig-cxx.cmd" \
  -DCMAKE_AR="$T/wrap/zig-ar.cmd" -DCMAKE_RANLIB="$T/wrap/zig-ranlib.cmd" -DCMAKE_RC_COMPILER="$T/wrap/zig-rc.cmd" -DCMAKE_DLLTOOL="$T/wrap/zig-dlltool.cmd" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="${K4A_CPU:--mcpu=x86_64_v3}" -DCMAKE_CXX_FLAGS="${K4A_CPU:--mcpu=x86_64_v3}" -DK4A_TURNED_ON_GIT_SUBMODULES_RECURSE=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -Wno-dev -Wno-deprecated "$@"
