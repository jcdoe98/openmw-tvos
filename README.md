# Silt Strider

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

### Step 1: run the server (Propylon)

```sh
python3 propylon.py
```

- Get it from the [Propylon](https://github.com/jcdoe98/propylon) repository.
- Saves go in `~/GameSaves`, game files and mods in `~/GameData`. It listens on port `8737`.
- To keep it running on a Mac, use the included LaunchAgent, `com.<name>.propylon.plist` (edit its paths).
- Open `http://<your-mac>.local:8737/` for a setup page showing what each game still needs and when the Apple TV last checked in.
- The TV finds the server by itself (Bonjour). No addresses to type.

### Step 2: game files

- Copy your whole Morrowind folder (the one with `Data Files` and `Morrowind.ini` in it) into `~/GameData/openmw/`.
- The TV only takes `Data Files` and `Morrowind.ini`: about 1.8 GB for the GOG version, every file checked with SHA-256.
- On first launch it imports your `Morrowind.ini` with OpenMW's own importer. (Skip that and the menus go magenta.)

### Step 3: textures (optional if you play vanilla, really important if you use mods)

Convert textures first with `tools/convert-textures.sh`:

```sh
# the game's own textures
tools/convert-textures.sh vanilla "<path to Data Files>" <output folder>

# a texture mod (optional max size, e.g. 512)
tools/convert-textures.sh mod <mod's textures folder> <output folder> [max size]
```

- You get `textures/*.ktx` in ETC2: half a byte per pixel for opaque textures, one byte for ones with transparency (EAC alpha).
- Textures that would convert badly (about 280 of the game's 4,800), and the menu frame pieces, stay uncompressed so they look exactly right.
- `<output folder>-check.tsv` says how well each texture converted.
- Where both exist, the game uses the `.ktx` over the `.dds`.
- Mac only for now: the encoder (`dds2ktx`) is Swift, built with `tools/build-dds2ktx.sh` (it expects an etcpak source folder at a fixed path). A Python version is on the TODO.
- Not yet confirmed: for the downloading build, drop the converted output into `Mods` as its own folder.

### Step 4: mods

- One folder per mod in `~/GameData/openmw/Mods`, laid out like `Data Files` (meshes, textures, `.esp`, `.bsa`…). A mod packed one folder too deep still works.
- Folders load in name order, sorted like Finder ("2" before "10"). Later ones win when two mods change the same file, and plugins switch on in the same order.
- Want a different plugin order? Put a `load order.txt` in `Mods`.
- Convert texture mods too (step 3).

### Step 5: install the app

- Upload the IPA through Atvloadly's web page. The IPA is small (about 40 MB): the game files come from Propylon on first launch.

### Step 6: first launch

- It finds the server, downloads the game files and mods, imports the ini, and starts.
- Saves go back to the server, in `~/GameSaves/openmw/<character>/`. Overwritten saves are kept in `.versions`.

## Limits

- **Storage:** tvOS may clear the app's storage when it's short on space. The game then downloads its files again (a few minutes) and gets your saves back from the server.
- **Memory:** distant objects are off, to stay under the TV's 2.1 GB per-app limit.
- **Setup:** the server is a manual step for now. A one-click installer is on the TODO.
- **Converter:** Mac only, for now.

## How does it all work?

The Apple TV kills any app that goes over about 2 GB of memory (2.1 GB on the A15 model). Vanilla Morrowind fits fine as long as you don’t switch on every graphics option, but mods eat into that headroom fast.

Morrowind’s textures are DDS files. The ATV’s GPU has no silicon for them, so they get unpacked up front and kept uncompressed, at 4 bytes a pixel. What it does have silicon for is ETC2. It’s all the same to me, so I transcoded the textures. Vanilla saves 20–50 MB depending on where you are; with Morrowind Enhanced Textures 1k (cut down to 512 for RAM’s sake), I saved 120–300 MB.

The game files live on the server, not the ATV, because the ATV has a pesky habit of erasing your cache when it wants the space back. tvOS only guarantees the contents of the .ipa and 500 KB of cache. And there’s no USB port, so you can’t attach… anything.

Enter NAS. Propylon hands the games their files and saves when they ask, and the games upload their saves to it within seconds of saving, so nothing gets lost when tvOS tidies up. Install the IPA with Atvloadly, drop your game files and mods into the folders, and you’re up and running. :)

Once it has its files, the game runs natively on the ATV. OpenMW 0.52 renders with OpenGL, which the ATV doesn’t have; it only has the pared-back mobile version, OpenGL ES, and even that’s deprecated. gl4es bridges the gap, and you still get OpenMW’s shader water with reflections, shadows, distant land and weather fog.

Oh, no distant objects.  I have no clue why, either.  It’s a fast travel problem.  When you fast travel, the cells you have loaded get released, and the cells you are entering get loaded. The engine is hanging onto stuff—-textures or meshes—even after leaving those cells, and I’m not entirely sure why.  My guess is its something really deep in how Gamebryo works, like an internal tracking system that doesn’t really matter on a reasonable pc but which is brutal on an ATV, lol.
