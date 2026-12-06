#!/bin/bash
# Builds OpenMW's dependencies as static arm64 libraries for tvOS.
# usage: build-deps.sh device|sim   -> deps/tvos (device) or deps/tvos-sim (Apple TV simulator)
#        ONLY=gl4es build-deps.sh sim  -> rebuild just one library (SDL2 freetype libpng jpeg lz4 boost gl4es osg luajit ffmpeg icu)
# Sources are in deps/src; OpenSceneGraph and gl4es come from ~/Projects/openmw-deps (patched for gl4es and tvOS).
set -euo pipefail
PLATFORM=${1:?usage: build-deps.sh device|sim}
T=$HOME/Projects/openmw-tvos
SRC=$T/deps/src
if [ "$PLATFORM" = sim ]; then
  SDK_NAME=appletvsimulator; P=$T/deps/tvos-sim; BUILD=$T/deps/build-sim; MINFLAG="-target arm64-apple-tvos17.0-simulator"
else
  SDK_NAME=appletvos; P=$T/deps/tvos; BUILD=$T/deps/build; MINFLAG=-mappletvos-version-min=17.0
fi
SDK=$(xcrun --sdk $SDK_NAME --show-sdk-path)
CC=$(xcrun --sdk $SDK_NAME --find clang)
CXX=$(xcrun --sdk $SDK_NAME --find clang++)
FL="-arch arm64 -isysroot $SDK $MINFLAG"
mkdir -p $P/lib $P/include $BUILD
CM=(-G Ninja -Wno-dev -DCMAKE_SYSTEM_NAME=tvOS -DCMAKE_OSX_SYSROOT=$SDK_NAME -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX=$P
  -DCMAKE_PREFIX_PATH=$P -DCMAKE_FIND_ROOT_PATH=$P -DCMAKE_POLICY_VERSION_MINIMUM=3.5)
step() { echo "== $1"; }
want() { [ -z "${ONLY:-}" ] || [ "$ONLY" = "$1" ]; }
cmake_lib() { # name source-dir [cmake args...]
  local name=$1 dir=$2; shift 2
  cmake -S "$dir" -B $BUILD/$name "${CM[@]}" "$@" >$BUILD/$name.log 2>&1
  cmake --build $BUILD/$name --target install >>$BUILD/$name.log 2>&1 || { tail -20 $BUILD/$name.log; exit 1; }
}

if want SDL2; then
  step SDL2;     cmake_lib SDL2 $HOME/Projects/openmw-tvos/deps/src/SDL2 -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TEST=OFF
fi
if want freetype; then
  step freetype; cmake_lib freetype $HOME/Projects/openmw-tvos/deps/src/freetype -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_PNG=ON -DFT_REQUIRE_ZLIB=ON
fi
if want libpng; then
  step libpng;   cmake_lib libpng $SRC/libpng -DPNG_SHARED=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF -DPNG_FRAMEWORK=OFF
fi
if want jpeg; then
  step jpeg;     cmake_lib jpeg $SRC/libjpeg-turbo -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DENABLE_SHARED=OFF -DWITH_TURBOJPEG=OFF -DWITH_TOOLS=OFF -DWITH_TESTS=OFF
fi
if want lz4; then
  step lz4;      cmake_lib lz4 $SRC/lz4/build/cmake -DLZ4_BUILD_CLI=OFF -DBUILD_STATIC_LIBS=ON
fi
if want boost; then
  step boost;    cmake_lib boost $SRC/boost "-DBOOST_INCLUDE_LIBRARIES=iostreams;program_options;geometry;optional;any" -DBOOST_IOSTREAMS_ENABLE_ZSTD=OFF -DBOOST_IOSTREAMS_ENABLE_LZMA=OFF
fi

if want gl4es; then
  step gl4es  # it writes its library into its source tree, shared with the Mac build: build a private copy instead
  G=$BUILD/gl4es-src; rsync -a --delete --exclude lib ~/Projects/openmw-deps/gl4es-mac/src/ $G/
  cmake -S $G -B $BUILD/gl4es "${CM[@]}" -DNOX11=ON -DNOEGL=ON -DSTATICLIB=ON -DNO_LOADER=ON -DNO_INIT_CONSTRUCTOR=ON -DDEFAULT_ES=2 >$BUILD/gl4es.log 2>&1
  cmake --build $BUILD/gl4es >>$BUILD/gl4es.log 2>&1 || { tail -20 $BUILD/gl4es.log; exit 1; }
  cp $G/lib/libGL.a $P/lib/libgl4es.a
  mkdir -p $P/include/gl4es-root $P/include/gl4es $P/include/gl4es-extra
  cp -R $G/include/. $P/include/gl4es-root/
  cp $G/include/gl4eshint.h $G/include/gl4esinit.h $P/include/gl4es/
  cp ~/Projects/openmw-deps/gl4es-mac/extra/gl4es_extra.h $P/include/gl4es-extra/
fi

if want osg; then
  step osg
  GI=$P/include/gl4es-root
  cmake_lib osg ~/Projects/openmw-deps/osg-src \
    -DOPENGL_PROFILE=GL1 -DOSG_GL1_AVAILABLE=ON -DOSG_GL2_AVAILABLE=OFF -DOSG_GL3_AVAILABLE=OFF -DOSG_GLES1_AVAILABLE=OFF -DOSG_GLES2_AVAILABLE=OFF -DOSG_GLES3_AVAILABLE=OFF \
    -DOSG_GL_LIBRARY_STATIC=OFF -DOSG_GL_DISPLAYLISTS_AVAILABLE=OFF -DOSG_GL_MATRICES_AVAILABLE=ON -DOSG_GL_VERTEX_FUNCS_AVAILABLE=ON -DOSG_GL_VERTEX_ARRAY_FUNCS_AVAILABLE=ON -DOSG_GL_FIXED_FUNCTION_AVAILABLE=ON \
    "-DOPENGL_HEADER1=#include <GL/gl.h>" "-DOPENGL_HEADER2=#include <gl4es_extra.h>" "-DCMAKE_CXX_FLAGS=-isystem $P/include/gl4es-extra -isystem $GI" "-DCMAKE_C_FLAGS=-isystem $GI" \
    -DOSG_GL_EMULATION_INCLUDE_DIR=$GI -DOSG_GL_EMULATION_LIBRARY=$P/lib/libgl4es.a "-DCARBON_LIBRARY=-framework Foundation" "-DCOCOA_LIBRARY=-framework Foundation" \
    -DOSG_WINDOWING_SYSTEM=None -DDYNAMIC_OPENTHREADS=OFF -DDYNAMIC_OPENSCENEGRAPH=OFF -DOSG_CPP_EXCEPTIONS_AVAILABLE=TRUE -DOSG_TEXT_USE_FONTCONFIG=OFF \
    -D_OPENTHREADS_ATOMIC_USE_GCC_BUILTINS_EXITCODE=0 -D_OPENTHREADS_ATOMIC_USE_GCC_BUILTINS_EXITCODE__TRYRUN_OUTPUT= -D_OPENTHREADS_ATOMIC_USE_BSD_ATOMIC_EXITCODE=1 -D_OPENTHREADS_ATOMIC_USE_BSD_ATOMIC_EXITCODE__TRYRUN_OUTPUT= \
    -DBUILD_OSG_APPLICATIONS=OFF -DBUILD_OSG_PLUGINS_BY_DEFAULT=OFF -DBUILD_OSG_DEPRECATED_SERIALIZERS=OFF -DBUILD_OSG_EXAMPLES=OFF \
    -DBUILD_OSG_PLUGIN_OSG=ON -DBUILD_OSG_PLUGIN_DDS=ON -DBUILD_OSG_PLUGIN_TGA=ON -DBUILD_OSG_PLUGIN_BMP=ON -DBUILD_OSG_PLUGIN_JPEG=ON -DBUILD_OSG_PLUGIN_PNG=ON -DBUILD_OSG_PLUGIN_FREETYPE=ON -DBUILD_OSG_PLUGIN_KTX=ON \
    -DFREETYPE_INCLUDE_DIRS=$P/include/freetype2 -DFREETYPE_LIBRARY=$P/lib/libfreetype.a -DPNG_PNG_INCLUDE_DIR=$P/include -DPNG_LIBRARY=$P/lib/libpng16.a -DJPEG_INCLUDE_DIR=$P/include -DJPEG_LIBRARY=$P/lib/libjpeg.a
fi

if want luajit; then
  step luajit  # interpreter only: tvOS forbids JIT
  L=$BUILD/luajit-src; rsync -a --delete $SRC/luajit/ $L/; git -C $L clean -xdfq  # the source tree may hold another platform's objects
  make -C $L -j8 DEFAULT_CC=clang CROSS="$(dirname $CC)/" TARGET_FLAGS="$FL" TARGET_SYS=iOS XCFLAGS=-DLUAJIT_DISABLE_JIT BUILDMODE=static amalg >$BUILD/luajit.log 2>&1
  mkdir -p $P/include/luajit-2.1; cp $L/src/libluajit.a $P/lib/libluajit-5.1.a
  cp $L/src/{lua.h,lualib.h,lauxlib.h,luaconf.h,lua.hpp,luajit.h} $P/include/luajit-2.1/
fi

if want ffmpeg; then
  step ffmpeg  # Morrowind's formats only: Bink video and audio, MP3, WAV, Vorbis
  mkdir -p $BUILD/ffmpeg; (cd $BUILD/ffmpeg && $SRC/ffmpeg/configure --prefix=$P --enable-cross-compile --target-os=darwin --arch=aarch64 --cc="$CC" --sysroot=$SDK \
    --extra-cflags="-arch arm64 $MINFLAG" --extra-ldflags="-arch arm64 $MINFLAG" \
    --disable-everything --disable-programs --disable-doc --disable-network --disable-autodetect --disable-shared --enable-static --enable-pic \
    --disable-avdevice --disable-avfilter --enable-swscale --enable-swresample \
    --enable-demuxer=bink,mp3,wav,ogg --enable-decoder=bink,binkaudio_rdft,binkaudio_dct,mp3,mp3float,pcm_s16le,pcm_u8,pcm_s24le,adpcm_ms,adpcm_ima_wav,vorbis \
    --enable-parser=mpegaudio,vorbis >$BUILD/ffmpeg.log 2>&1 && make -j10 install >>$BUILD/ffmpeg.log 2>&1)
fi

if want icu; then
  step icu  # cross build needs the host tools from the device build's host pass
  # data built from ICU's raw data (icu4c-70_1-data.zip swapped into src/icu/source/data) through OpenMW's filter: a few MB instead of 30
  H=$T/deps/build/icu-host; [ -x $H/bin/genrb ] || { echo "build deps for device first (ICU host tools)"; exit 1; }
  rm -rf $BUILD/icu; mkdir -p $BUILD/icu; (cd $BUILD/icu && env ICU_DATA_FILTER_FILE=$HOME/Projects/openmw-0.52/extern/icufilters.json CC="$CC" CXX="$CXX" CFLAGS="$FL" CXXFLAGS="$FL -std=c++17" LDFLAGS="$FL" \
    $SRC/icu/source/configure --host=aarch64-apple-darwin --with-cross-build=$H --prefix=$P --enable-static --disable-shared \
    --disable-tools --disable-tests --disable-samples --disable-icuio --disable-extras --with-data-packaging=static >$BUILD/icu.log 2>&1 \
    && make -j10 >>$BUILD/icu.log 2>&1 && make install >>$BUILD/icu.log 2>&1)
fi

echo "done: $P"
