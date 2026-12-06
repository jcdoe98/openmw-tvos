# Shared settings for building OpenMW's dependencies as static tvOS (device, arm64) libraries into deps/tvos
T=$HOME/Projects/openmw-tvos
P=$T/deps/tvos
SRC=$T/deps/src
BUILD=$T/deps/build
TVOS_CMAKE=(-G Ninja -Wno-dev -DCMAKE_SYSTEM_NAME=tvOS -DCMAKE_OSX_SYSROOT=appletvos -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX=$P
  -DCMAKE_PREFIX_PATH=$P -DCMAKE_FIND_ROOT_PATH=$P -DCMAKE_POLICY_VERSION_MINIMUM=3.5)
