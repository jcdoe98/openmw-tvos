# Morrowind on Apple TV

The tvOS app around [OpenMW](https://github.com/jcdoe98/openmw-appletv) (branch `appletv`), its build scripts,
and the tools players need:

- `app/`: the XcodeGen app (`project.yml`), icons, default settings (`app/files`). Two targets: the personal build
  (game files and mods inside the app) and the shareable build (game files, mods and saves from the player's own
  [savehub](https://github.com/jcdoe98/savehub) server).
- `tools/`: the texture converter (`convert-textures.sh`: Morrowind's and mods' DDS textures to ETC2/KTX, which the
  Apple TV's GPU needs; `bsa_extract.py`, `vanilla_textures.py`, `cap_dds.py`, the `dds2ktx` encoder), the mod
  bundler (`bundle-mods.sh`), and Lua test scripts.
- `deps/`: builds the tvOS dependencies (`build-deps.sh`, `common.sh`); `configure-openmw.sh`, `patches/`.
- `TODO.md`: the state of the port.

Not included: Morrowind itself and mods (players use their own copies), build output.
