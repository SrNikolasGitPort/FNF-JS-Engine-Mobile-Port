# JS Engine – Android (Mobile Port)

## Install
1. Download `JS-Android.apk` from the **Releases** page.
2. Install it (allow "install unknown apps" for your browser/file manager if Android asks).
3. First launch: the game asks for access to files (needed to create the `.JSEMobile` folder), then copies its files out of the APK ("Preparing game files"). This only happens the first time and after an update.

One APK works on every phone: it contains 32-bit (armeabi-v7a) and 64-bit (arm64-v8a) code, Android 6.0 or newer.

## Where are my files?
`/storage/emulated/0/.JSEMobile/` (hidden folder in the phone's main storage; turn on "show hidden files" in your file manager)

- `assets/` – game files (extracted automatically, do not edit)
- `mods/` – drop your mods here (same folders as the desktop version)
- `crash/` – crash logs

Only the shared storage is used. If you deny the permission the game waits on the permission screen; tap the screen to open it again.

## Controls
Every screen only shows the buttons it uses, with a caption on each one.
- **Intro and title screen:** no buttons, tap anywhere to skip / start.
- **Menus:** D-pad, **A** (OK) and **B** (Back). The Main Menu also has an **Editors** button; Story Mode adds **Changers** (X) and **Reset** (Y). Freeplay has **Listen** (X), **Gameplay Settings** (C), **Reset** (Y) and **Z**: hold it while pressing up/down to scroll the song list fast (the buttons sit in two columns at the bottom right, A/B at the bottom); Options, Achievements and Note Offset have **Reset**; Note Colors only A, B and Reset; the Mods list only up/down and B.
- **Songs:** the screen is split into four lanes (the hitbox). Hold a lane for sustain notes, slide a finger between lanes, use as many fingers as you want. The pause button sits in the right black bar when your phone is wider than 16:9 (Bot Energy goes in the left one); on a 16:9 screen it stays in the top-right corner.
- **Editors:** a small grid of square keys (Space, W/A/S/D, arrows, Enter, Ctrl/Shift/Alt...) is shown at the bottom right, different for each editor. Ctrl / Shift / Alt (the yellow ones) are sticky: tap once to hold, again to release. The button in the corner hides/shows the grid. The Android Back gesture works as Esc.
- The Android **Back** button/gesture goes back in menus and pauses in songs.
- Opening the pause menu, game over, or any cutscene swaps the lanes for the menu buttons automatically. Hold a finger on a video cutscene to skip it.

## Mobile Options (Options → Mobile Options)
| Option | What it does |
|---|---|
| Screen | **Ratio**: normal 16:9, black bars on wide phones. **Full Screen**: same picture, HUD and menus in the same place as Ratio, but the scenery (stage / menu background) fills the bars, so there are no black bars and nothing is zoomed or cut. **Stretched**: distorts the picture to fill the display |
| Pad Opacity | how visible the menu buttons are (0% = invisible but still working) |
| Hitbox Opacity | how visible the lanes are (0% = invisible but still working) |
| Hitbox Position | Full height or Bottom only |
| Hide Hitbox Hints | never draw the lanes (they keep working) |
| Hide Pause Button | removes the pause button, pause with the Back button or gesture of the phone |
| Extra Buttons | 0 to 4 flat buttons next to the lanes. Each one types a keyboard key (Space, Ctrl, Shift...) for mods that need it |
| Extra Buttons Position | **Bottom** (row under the lanes), **Top** (row above) or **Middle** (a fifth column between the lanes, like 5K) |
| Extra Button 1-4 Key | the key each extra button presses |
| Allow Phone Screensaver | lets the screen turn off while the game is open |

With extra buttons the lanes get shorter to make room for them.

## Render Mode
Options → Game Rendering → Video Rendering Mode saves the song you play as a video.
On Android it is an `.mp4` (H.264 + AAC) made by the phone's own encoder, with the song's Inst and Voices as sound (sound effects are not recorded). It is saved in `Movies/JS Engine`.
On iOS it is a Motion JPEG `.avi` without sound, saved in the `renders` folder of the game folder. Players like VLC open it.
The picture is scaled down to 720p so the phone can keep up.

## Building it yourself
Run the **Android Build** workflow (Actions tab → *Run workflow*). It builds the APK with both CPU types and, if "publish" is ticked, creates the GitHub Release with only the APK attached.

To keep the same signature between releases (so an installed copy can be *updated* instead of reinstalled) add these repository secrets:
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`.

Local build (needs Android SDK + NDK r27 and JDK 17 configured with `lime config`):
```
haxelib run lime build android -armv7 -arm64 -release
```

## Known limits (V1)
- The editors are made for mouse and keyboard: touch drives the mouse part and the on-screen key grid covers the shortcuts, but they are still cramped on a small screen.
- Text boxes use the on-screen keyboard.
- Discord Rich Presence and native file dialogs are desktop-only.

## Mods and scripts
- Lua scripts and `runHaxeCode` work as on desktop. Common classes (Math, Std, FlxColor, FlxMath, FlxText, FlxTrail, Note, StrumNote...) are available to Haxe code without `addHaxeLibrary`.
- Android file names are case sensitive. The game now finds a mod file even when its name is written with different upper/lower case than the file on disk (`Images/BF.png` vs `images/bf.png`).

## Keyboard
A USB or Bluetooth keyboard works everywhere (menus, songs, editors). Open **Options > Controls** to set your own keys, the same screen as on a computer: pick an action with the D-pad + A, press the new key on the keyboard, press B to cancel. Keys are saved with the other options.

The FPS / memory counter is kept away from the screen corner so notches and rounded corners do not hide it.

## Crashes and 32-bit phones

- On a crash the game shows the crash screen (tap anywhere to restart) and saves the log in `/storage/emulated/0/.JSEMobile/crash/`. Send the newest file when reporting a problem.
- 32-bit phones start with lighter defaults (GPU texture cache on, 4 note splashes max) because they run out of memory easily. You can change both in the options.

## Scripts: Lua and Haxe

- **Lua** works as on PC. Scripts go in `.JSEMobile/mods/scripts/` (global), `mods/<Mod>/scripts/` (that mod), `mods/<Mod>/stages/`, `custom_events/`, `custom_notetypes/` and `characters/`. File and folder names are matched without caring about upper/lower case, because Android is case sensitive.
- **Haxe inside Lua**: `runHaxeCode`, `runHaxeFunction` and `addHaxeLibrary` work, and the usual classes (Math, Std, FlxColor, FlxMath, FlxText, FlxTrail, FlxBackdrop, Note, StrumNote, Song, File, FileSystem, Json...) are available without importing. `addHaxeLibrary` now also finds enums and warns on screen when a class does not exist in the build.
- **Standalone Haxe scripts (`.hx`)**: put `foo.hx` anywhere a Lua script can go (scripts folders, `stages/<stage>.hx`, `custom_events/<event>.hx`, `custom_notetypes/<type>.hx`, `characters/<name>.hx`). If both `foo.lua` and `foo.hx` exist, the Lua one is used. The functions you define (`onCreate`, `onCreatePost`, `onUpdate`, `onBeatHit`, `onStepHit`, `onSpawnNote`, `onEvent`...) are called like Lua callbacks. Inside the script you use Haxe directly: `game` is the PlayState (so `game.boyfriend`, `game.camHUD`, `game.add(...)` work), plus `FlxG`, `FlxTween`, `Paths`, `Conductor`, `ClientPrefs`, `setVar` / `getVar`, and the classes listed above. The Lua helper functions (`makeLuaSprite`, `setProperty`...) are not callable from a `.hx` script.
- Script errors show on screen in red instead of closing the song.

## Shaders (.frag and .vert)

Runtime shaders work the same in Lua and in Haxe scripts, on every phone:

- Put them in `mods/<your mod>/shaders/` (or `mods/shaders/`, or `assets/shaders/`): `name.frag`, `name.vert`, or both. Only a `.vert` or only a `.frag` is fine.
- Lua: `initLuaShader('name')`, then `setSpriteShader`, `setCameraShader`, `setShaderFloat`, `setShaderFloatArray`, `setShaderInt`, `setShaderBool`, `setShaderSampler2D`, ...
- Haxe: `var sh = makeShader('name'); sprite.shader = sh;` (returns `null` and prints a red message if the shader is missing). `FlxRuntimeShader`, `ShaderFilter` and `ErrorHandledRuntimeShader` are available too.
- Phones use OpenGL ES, which is stricter than a PC. The engine adapts shaders for you: `#version` lines are dropped and a fragment shader that has no `precision` line gets `precision mediump float;`. Shaders that start with `#pragma header` (the normal way) need nothing.
- A shader that fails to compile does not crash the game: you get a message and a log in the `logs` folder.

## Credits

Mobile port by **Sr Naiko**: https://youtube.com/@srnaikoxz

## Touch button images and hitbox layout

The on-screen buttons are plain PNGs in `assets/preload/images/mobile/` (arrows, A/B/X/Y/C/Z, the editors button, the `key_*.png` keys of the editors, `lane.png` and the pause button sheet `pauseButton.png` / `pauseButton.xml`).
Where the lanes and extra buttons go is written in `hitbox.xml` (fractions of the screen, one `<layout>` per position), and the menu buttons in `pad.xml` (game pixels). Extra buttons use the same image as the lanes.
To change them, edit those files or drop files with the same names in `mods/images/mobile/`.
`pill.png` and `lane.png` are white on purpose, the game tints them.

The pause button and the circle behind it (`pauseButton.*`, `pauseCircle.png`) are the ones from Friday Night Funkin' by The Funkin' Crew.
