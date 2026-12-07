What it is

• Morrowind (Game of the Year: Tribunal and Bloodmoon) on Apple TV, using OpenMW 0.52 RC1.
• Tested on the Apple TV 4K, 3rd generation (A15). Needs tvOS 17 or later.
• Runs at 1080p, 60 fps.
• Played with a game controller: menus work with the d-pad, L1/R1 switch tabs, and there's an on-screen keyboard for names.
• Players bring their own Morrowind (GOG, Steam or CD). The app contains no game files.
• Mods are supported.

What you need

• Apple TV 4K (A15).
• Your own Morrowind.
• A Mac on the same network, to run the server. Any machine with Python 3 works: Mac, Raspberry Pi, Linux.
• Atvloadly, to install the app. A free Apple account is fine; Atvloadly re-signs the app every 7 days by itself.

Spellings and names

• OpenMW, Atvloadly, tvOS, Bonjour, savehub
• ETC2, EAC (the alpha part), KTX (the file format), DDS (Morrowind's original texture files)
• BSA (Morrowind's archives), ESM / ESP (master files and plugins), Morrowind.ini, Data Files
• etcpak (the encoder the converter uses), gl4es (translates OpenGL to the Apple TV's OpenGL ES)

Step 1: run the server (savehub)

• python3 savehub.py (repository: savehub). It uses only Python's standard library.
• Defaults: saves go in ~/GameSaves, game files and mods in ~/GameData, port 8737.
• To keep it running on a Mac: the included com.jcdoe98.savehub.plist is a LaunchAgent (edit its paths).
• Setup page: http://<your-mac>.local:8737/ in a browser. It shows what each game still needs and when the Apple TV last checked in.
• The TV finds the server on its own via Bonjour, so nobody types an address.

Step 2: game files

• Copy your whole Morrowind folder (the one holding Data Files and Morrowind.ini) into ~/GameData/openmw/.
• The TV copies only Data Files and Morrowind.ini, about 1.8 GB for the GOG version, and checks every file with SHA-256.
• First launch runs OpenMW's own ini importer on Morrowind.ini. Without it the menus come out magenta.

Step 3: textures (needed, or memory runs out)

• Why: the Apple TV's GPU can't use Morrowind's DDS textures directly. Unconverted, each one gets unpacked to full size in memory.
• Tool: tools/convert-textures.sh in the openmw-tvos repository.
• Game textures: convert-textures.sh vanilla "<path to Data Files>" <output folder>
• Texture mods: convert-textures.sh mod <mod's textures folder> <output folder> [max size, e.g. 512]
• Output: textures/*.ktx in ETC2. Opaque textures use ETC2 RGB (0.5 bytes per pixel); ones with transparency use ETC2 RGBA with EAC alpha (1 byte per pixel).
• A few textures that convert badly, plus the menu frame pieces, are stored uncompressed instead, so they stay exact.
• A -check.tsv file next to the output lists how accurately each texture converted.
• The game picks a .ktx over the original .dds wherever both exist.
• Mac only for now: the encoder (dds2ktx) is Swift. You build it with tools/build-dds2ktx.sh, which expects an etcpak source folder at a fixed path. A Python version for other machines is on the TODO.
• Unconfirmed: for the downloading (shareable) build, the intended route is to drop the converted output into Mods as its own folder. I haven't confirmed that on the TV. Your build has the textures built in.

Step 4: mods

• Location: ~/GameData/openmw/Mods, one folder per mod.
• Layout: each mod folder is laid out like Data Files (meshes, textures, .esp, .bsa…). A mod packed one level deeper still works.
• Order: folders load in name order, sorted like Finder ("2" before "10"). Later folders win where two mods change the same file, and their plugins are switched on in the same order.
• Override: a load order.txt file in Mods picks which plugins load and in what order.
• Texture mods need converting as in step 3.

Step 5: install the app

• Upload the IPA through Atvloadly's web page.
• The large personal IPA (1.8 GB) took about 6 minutes this way. Installing through Atvloadly's automation stalled with big files, but the web page worked.

Step 6: first launch

• It finds the server, downloads the game files and mods, imports the ini, then starts.
• Saves go back to the server: ~/GameSaves/openmw/<character>/. Overwritten saves are kept in .versions.

Limits to mention

• Storage: tvOS can clear an app's storage when space runs low. The game then downloads its files again (minutes) and restores saves from the server.
• Memory: distant objects are off, to stay inside the TV's 2.1 GB per-app memory limit.
• Setup: the server is a manual step today. A one-click installer is on the TODO.
• Converter: runs on a Mac only, for now.

One fix on my side: a code comment in the OpenMW changes says the textures are ASTC. They're ETC2, so I'll correct that comment.
