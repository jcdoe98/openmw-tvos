#!/bin/bash
# Configures OpenMW for tvOS against deps/build-deps.sh's libraries.
# usage: configure-openmw.sh device|sim   -> ~/Projects/openmw/build-tvos or build-tvos-sim; then ninja openmw there
set -euo pipefail
PLATFORM=${1:?usage: configure-openmw.sh device|sim}
T=$HOME/Projects/openmw-tvos
OMW=${OMW:-$HOME/Projects/openmw}   # OpenMW source; OMW=~/Projects/openmw-0.52 for 0.52
if [ "$PLATFORM" = sim ]; then
  P=$T/deps/tvos-sim; B=$OMW/build-tvos-sim; SDK_NAME=appletvsimulator
else
  P=$T/deps/tvos; B=$OMW/build-tvos; SDK_NAME=appletvos
fi
# no pkg-config on this Mac: hand CMake the FFmpeg versions from FFmpeg's own .pc files (0.52 checks them on every platform)
FFV=()
for c in AVCODEC AVFORMAT AVUTIL SWSCALE SWRESAMPLE; do
  lc=$(echo $c | tr A-Z a-z)
  FFV+=("-DFFmpeg_${c}_PKGCONF_VERSION=$(awk '/^Version:/{print $2}' $P/lib/pkgconfig/lib$lc.pc)")
done
cmake -S $OMW -B $B -G Ninja -Wno-dev \
  -DCMAKE_SYSTEM_NAME=tvOS -DCMAKE_OSX_SYSROOT=$SDK_NAME -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_PREFIX_PATH=$P -DCMAKE_FIND_ROOT_PATH=$P -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  "-DCMAKE_CXX_FLAGS=-isystem $P/include/gl4es-extra -isystem $P/include/gl4es-root -isystem $P/include" "-DCMAKE_C_FLAGS=-isystem $P/include/gl4es-root" \
  -DOSG_DIR=$P -DOSG_STATIC=TRUE -DOPENMW_USE_COLLADA=OFF -DCMAKE_DISABLE_FIND_PACKAGE_collada_dom=ON \
  -DOPENMW_GL4ES_MANUAL_INIT=ON -DOPENGL_gl_LIBRARY=$P/lib/libgl4es.a -DOPENGL_INCLUDE_DIR=$P/include/gl4es-root \
  "-DOPENMW_GL4ES_LINK_OPTIONS=-Wl,-force_load,$P/lib/libgl4es.a" \
  -DOPENMW_USE_SYSTEM_BULLET=OFF -DOPENMW_USE_SYSTEM_MYGUI=OFF -DOPENMW_USE_SYSTEM_YAML_CPP=OFF -DOPENMW_USE_SYSTEM_ICU=ON -DICU_ROOT=$P \
  -DSDL2_DIR= -DSDL2_INCLUDE_DIR=$P/include/SDL2 -DSDL2_LIBRARY=$P/lib/libSDL2.a -DSDL2MAIN_LIBRARY=$P/lib/libSDL2main.a \
  -DRUN_RESULT_VAR=0 \
  -DBUILD_OPENMW=ON -DBUILD_OPENCS=OFF -DBUILD_LAUNCHER=OFF -DBUILD_WIZARD=OFF -DBUILD_MWINIIMPORTER=OFF -DBUILD_ESSIMPORTER=OFF \
  -DBUILD_ESMTOOL=OFF -DBUILD_BSATOOL=OFF -DBUILD_NIFTEST=OFF -DBUILD_NAVMESHTOOL=OFF -DBUILD_BULLETOBJECTTOOL=OFF \
  -DBUILD_COMPONENTS_TESTS=OFF -DBUILD_OPENMW_TESTS=OFF -DOPENMW_OSX_DEPLOYMENT=FALSE "${FFV[@]}" "$@"
