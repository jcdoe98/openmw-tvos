N’wah, outlander!  You want WHAT on your Apple TV?  Well, I’ve heard stranger demands from an Ashlander…

xxxxx is a port of OpenMW 0.52 RC1 to the Apple TV.  It requires tvOS 17 or later, and can be sideloaded (no jailbreak required).  The control system has been reworked to be entirely manageable with a gamepad, including an on-screen keyboard.  And of course, mods are supported.

• Morrowind (Game of the Year: Tribunal and Bloodmoon) on Apple TV, using OpenMW 0.52 RC1.
• Tested on the Apple TV 4K, 3rd generation (A15). Needs tvOS 17 or later.
• Runs at 1080p, 60 fps.
• Played entirely with a game controller: menus work with the d-pad
• Mods are supported.

What you need

• Apple TV 4k*
• Your own Morrowind game files.
• A Computer capable of running Python 3 on the same network, to run the server.
• Atvloadly, to install the app. I use the same computer for both. :)

*I’ve only tested on my own ATV 4k 3rd generation.  YMMV.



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

**How does it all work?**
The Apple TV will kill your task if it exceeds 2 gb.  You must stay under 2 gb.  This isn’t a problem if you stick to vanilla Morrowind and don’t turn on all of the graphics filters.  But if you would like mods, this doesn’t give you much headroom.

Morrowind stores its textures in a proprietary format called DDS.  The ATV has no problem decompressing them, but it doesn’t have specialized silicon for doing this.  So, for the sake of speed, it decompresses all of its textures in advance and stores them uncompressed.  The ATV has specialized silicon for a different compression format, ETC2.  Its all the same to me, so I transcoded the textures.  Vanilla Morrowind, you’ll save about 50 mb on the run time I think.  I used Morrowind Enhanced Textures 1k (cut down to 512 for ram sake), and transcoded, I saved a few hundred mb.  

The game files are stored on the server, not the ATV.  The ATV has a pesky habit of erasing your cache files if it wants to use that space instead.  tvOS only guarantees you the contents of the .ipa and 500kb of cache space.  The ATV also doesn’t give you a USB port, so you can’t attach… anything.  

Enter NAS as a storage solution.  Save hub serves game files and saves when games requests and games automatically upload their backups to save hub ASAP, preventing hiccups in gaming. Just install the ipa via Atvloadly, drop your game files and mods into the folders, and you’re up and running.  :)

On device, after polling save hub for game files and saves, the game runs native on the ATV.  OpenMW 0.52 uses OpenGL for its back end.  The ATV doesn’t have OpenGL, but it does have the pared back mobile version, OpenGL ES.  Even then, it is deprecated and not the current version.  This implementation supports full OpenMW water shaders, distant land, fog, whatever else we did.

Spellings and names

• OpenMW, Atvloadly, tvOS, Bonjour, savehub
• ETC2, EAC (the alpha part), KTX (the file format), DDS (Morrowind's original texture files)
• BSA (Morrowind's archives), ESM / ESP (master files and plugins), Morrowind.ini, Data Files
• etcpak (the encoder the converter uses), gl4es (translates OpenGL to the Apple TV's OpenGL ES)
