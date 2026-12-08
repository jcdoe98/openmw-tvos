# Silt Strider: OpenMW for Apple TV

*N’wah, outlander! You want WHAT on your Apple TV? Well, I’ve heard stranger demands from an Ashlander…*

Silt Strider is Morrowind on your Apple TV: a port of OpenMW 0.52 RC1, sideloaded, no jailbreak required. Everything works from a gamepad, on-screen keyboard included. And of course, mods are supported.

- Morrowind with Tribunal and Bloodmoon (Game of the Year)
- Apple TV 4K\*, tvOS 17 or later
- 1080p, 60 fps
- Played entirely with a controller

## What you need

- An Apple TV 4K\*
- Your own Morrowind game files
- A computer on the same network that can run Python 3, for the server
- [Atvloadly](https://github.com/bitxeno/atvloadly), to install the app. I use the same computer for both. :)

\*I’ve only tested on my own ATV 4K, 3rd generation. YMMV.

## How to install

### 1. Set up the server (Propylon)

Propylon keeps your game files, mods and saves on your computer and hands them to the TV.

1. Download [Propylon](https://github.com/jcdoe98/propylon) and run it:
   ```sh
   python3 propylon.py
   ```
2. To keep it running on a Mac, edit the paths in the included `.plist` and copy it to `~/Library/LaunchAgents`.
3. Check it's up at `http://<your-computer>.local:8737/`. That page shows what's still missing.

The TV finds Propylon by itself, so there's no address to type.

### 2. Add Morrowind

Copy your whole Morrowind folder (the one with `Data Files` and `Morrowind.ini` in it) into `~/GameData/openmw/`.

The TV takes only `Data Files` and `Morrowind.ini` (about 1.8 GB for the GOG version) and imports your ini on first launch.

### 3. Convert textures (optional for vanilla, important with mods)

The Apple TV's GPU can't use Morrowind's DDS textures directly, so convert them to ETC2 (Mac only for now):

```sh
tools/build-dds2ktx.sh                                                     # once: builds the encoder
tools/convert-textures.sh vanilla "<path to Data Files>" <output folder>   # the game's textures
tools/convert-textures.sh mod <mod's textures folder> <output folder> 512  # a texture mod, capped at 512 px
```

- The game uses the converted `.ktx` over the original `.dds` wherever both exist.
- `<output folder>-check.tsv` lists how well each texture converted; the few that wouldn't convert cleanly stay uncompressed.
- Not yet confirmed: put the converted output in `Mods` as its own folder (step 4).

### 4. Add mods

- One folder per mod in `~/GameData/openmw/Mods`, laid out like `Data Files` (meshes, textures, `.esp`, `.bsa`…).
- Mods load in name order (sorted like Finder: "2" before "10"); later ones win when two change the same file.
- To pick plugins and their order yourself, add a `load order.txt` in `Mods`.

### 5. Install the app

Upload the IPA (about 40 MB) through [Atvloadly](https://github.com/bitxeno/atvloadly)'s web page.

### 6. Play

On first launch the app finds Propylon, downloads your game files and mods, and starts. Saves go back to Propylon (`~/GameSaves/openmw/`); overwritten saves are kept in `.versions`.

## Limits

- **Storage:** tvOS may clear the app's storage when it's short on space. The game then downloads its files again (a few minutes) and gets your saves back from the server.
- **Memory:** distant objects are off, to stay under the TV's 2.1 GB per-app limit.
- **Setup:** the server is a manual step for now. A one-click installer is on the TODO.
- **Converter:** Mac only, for now.
