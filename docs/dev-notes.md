# Developer notes: how it all works

The Apple TV kills any app that goes over about 2 GB of memory. Vanilla Morrowind fits fine as long as you don’t switch on every graphics option, but mods eat into that headroom fast.

Morrowind’s textures are DDS files. The ATV’s GPU has no silicon for them, so they get unpacked up front and kept uncompressed, at 4 bytes a pixel. What it does have silicon for is ETC2. A picture of a sword is a picture of a sword, so I transcoded the textures. Vanilla saves 20–50 MB depending on where you are; with Morrowind Enhanced Textures 1k (cut down to 512 for RAM’s sake), I saved 120–300 MB.

The game files live on the server, not the ATV, because the ATV has a pesky habit of erasing your cache when it wants the space back. tvOS only guarantees the contents of the .ipa and 500 KB of cache. And there’s no USB port, so you can’t attach… anything.

Enter NAS. Propylon hands the games their files and saves when they ask, and the games upload their saves to it within seconds of saving, so nothing gets lost when tvOS tidies up. Install the IPA with Atvloadly, drop your game files and mods into the folders, and you’re up and running. :)

Once it has its files, the game runs natively on the ATV. OpenMW 0.52 renders with OpenGL, which the ATV doesn’t have; it only has the pared-back mobile version, OpenGL ES, and even that’s deprecated. gl4es bridges the gap, and you still get OpenMW’s shader water with reflections, shadows, distant land and weather fog.

Oh, no distant objects.  I have no clue why, either.  It’s a fast travel problem.  When you fast travel, the cells you have loaded get released, and the cells you are entering get loaded. The engine is hanging onto stuff—-textures or meshes—even after leaving those cells, and I’m not entirely sure why.  It’s clearly part of the way the engine works, but I don’t get why. The kind of thing that doesn’t really matter on a reasonable PC but is brutal on an ATV, lol.

It might be related to the navmesh.  That’s an invisible map of traversable terrain that the game keeps for monsters and npcs, and it makes it as you go, so it gets bigger and bigger.  Mine has been a few hundred MB before.  Expanding that mesh to include objects beyond the default number of cells might be more than a streaming box can handle.

[Back to the README](../README.md)
