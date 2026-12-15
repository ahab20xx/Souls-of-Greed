# Souls of Greed

A Souls-like mod for classic **Diablo II: Lord of Destruction 1.13c**, where gold is your experience.

**What you do:** install three things (steps 1 to 3), then unzip Souls of Greed into a new folder and run one file (step 4). The install file does everything else: it copies your game into that folder, switches it to patch 1.13c, sets up fullscreen, installs the mod and makes a Desktop shortcut. To update later, run the same file again. It takes about 20 minutes the first time.

Souls of Greed only runs on **patch 1.13c**. A fresh install from Blizzard today is patch 1.14d, which won't work, so steps 2 and 3 get you the 1.13c files. You need to own **Diablo II** and **Lord of Destruction** (both CD keys, on your Blizzard account). Nothing here changes your normal Diablo II.

### Everything you'll download

| What | Where | File | Size |
|---|---|---|---|
| Diablo II + Lord of Destruction | Your Blizzard account: [account.battle.net/games](https://account.battle.net/games) → Downloads ([Blizzard's guide](https://support.blizzard.com/article/000013867)) | `Downloader_Diablo2_enUS.exe` and `Downloader_Diablo2_Lord_of_Destruction_enUS.exe` | small downloaders |
| D2SE 2.2.0 (1.13c game files + Glide wrapper) | [GamePressure download page](https://www.gamepressure.com/download.asp?ID=48384) | `D2SE_V2.2.0.exe` | 20.7 MB (21,701,709 bytes) |
| Project Diablo 2 installer (1.13c Game.exe) | [Direct download](https://storage.googleapis.com/project-diablo-2-website-public/installer/ProjectD2Installer.exe) (from [projectdiablo2.com/download](https://projectdiablo2.com/download)) | `ProjectD2Installer.exe` | 35.6 MB (37,374,204 bytes) |
| Souls of Greed | [Newest release](https://github.com/ahab20xx/Souls-of-Greed/releases/latest) | `SoulsOfGreed.zip` | about 2 MB |

The sizes are the exact files the developer used, so if yours match, you have the right ones.

---

## Step 1. Install the stock game

1. Go to [account.battle.net/games](https://account.battle.net/games) and sign in. Your **Diablo II** and **Lord of Destruction** keys have to be on your account; if they aren't, add them there first. Scroll to **Downloads** (classic games) and download both installers, for Windows, in English: `Downloader_Diablo2_enUS.exe` and `Downloader_Diablo2_Lord_of_Destruction_enUS.exe`. If anything goes wrong, follow [Blizzard's install guide](https://support.blizzard.com/article/000013867).
2. Run the **Diablo II** installer first, then the **Lord of Destruction** installer. Enter your keys and choose a full install. Keep the default folder: `C:\Program Files (x86)\Diablo II`.
3. Start the game once, get to the main menu, and quit. This writes its settings to Windows.

Your game is now 1.14d. That's expected.

## Step 2. Install D2SE 2.2.0 (provides the 1.13c game files and the Glide wrapper)

D2SE is a free, long-standing mod manager by Seltsamuel. It contains the original, unmodified 1.13c files from Blizzard's patch, plus Sven's Glide wrapper for fullscreen.

1. Open the [GamePressure D2SE 2.2.0 page](https://www.gamepressure.com/download.asp?ID=48384) and click its download button. You get `D2SE_V2.2.0.exe`, 20.7 MB (21,701,709 bytes).
2. Run it and install it **into your Diablo II folder** (`C:\Program Files (x86)\Diablo II`).
3. Check that the folder `C:\Program Files (x86)\Diablo II\D2SE\CORES\1.13c` now exists and is full of `.dll` files. It also has `patch_d2.mpq`.

## Step 3. Install Project Diablo 2 (provides the 1.13c Game.exe)

D2SE doesn't include the 1.13c `Game.exe` the mod needs. The developer got it from the Project Diablo 2 installer.

1. Download [`ProjectD2Installer.exe`](https://storage.googleapis.com/project-diablo-2-website-public/installer/ProjectD2Installer.exe) (35.6 MB, 37,374,204 bytes). That's the file behind the Download button on [projectdiablo2.com/download](https://projectdiablo2.com/download).
2. Run it and let it install into your Diablo II folder. You don't have to play PD2.
3. Check that `C:\Program Files (x86)\Diablo II\ProjectD2\Game.exe` exists. It's small, about 60 KB.

## Step 4. Install Souls of Greed

1. Make a new, empty folder on your Desktop named **`Souls of Greed`**. (Not inside Program Files.)
2. Download `SoulsOfGreed.zip` from the [newest release](https://github.com/ahab20xx/Souls-of-Greed/releases/latest) and unzip it into that folder.
3. Double-click **`Install or Update Souls of Greed.bat`** and answer **Y** to its questions. It:
   - finds your Diablo II and copies its game files (about 2 GB) into this folder,
   - switches this copy to 1.13c using your D2SE and Project Diablo 2 files (the 1.14 files go into `backup_1.14`),
   - downloads the newest Souls of Greed and installs it, backing up anything it replaces into `backup_souls`,
   - sets up Glide fullscreen and the save folder, and puts a **Souls of Greed** shortcut on your Desktop.
4. Play with the **Souls of Greed** shortcut (or `Play Mod.bat` in the folder).

**Updating:** run `Install or Update Souls of Greed.bat` again. It only downloads the new mod files.

**Removing:** run `Uninstall Souls of Greed.bat`. It removes the mod's files, puts back anything it replaced and undoes its Windows settings. Your characters stay. You can also just delete the folder.

---

### Notes

- **Don't connect to Battle.net from the Souls of Greed folder.** Battle.net would patch it back to 1.14. Use **Other Multiplayer → Open Battle.net / TCP/IP** for co-op.
- Your Souls of Greed characters are saved in `Souls of Greed\Save` (the script points the game there) and aren't touched by updates. The mod also keeps its merc and ear files there.
- If you changed `SoulsMod.ini`, an update replaces it. Your old one is kept in `backup_souls\previous_<date>`.
- The game closing properly after you quit is handled by the mod. If it ever stays open in Task Manager, tell the developer and send `SoulsMod.log`.
- The picture fills a widescreen monitor by stretching the 800x600 image. True widescreen (more of the world on screen) isn't in the mod yet; the mod's camera zoom shows more of the world instead.

## If you'd rather do it by hand

The install file does all of this for you. These are the same steps, in case it ever stops and asks you to.

1. Copy the files in `C:\Program Files (x86)\Diablo II` (the files only, not the subfolders) into your `Souls of Greed` folder.
2. In the new folder, make a folder named `backup_1.14` and **move** these three files into it: `Game.exe`, `Diablo II.exe` and `patch_d2.mpq`.
3. Copy **everything** from `C:\Program Files (x86)\Diablo II\D2SE\CORES\1.13c` (all the `.dll` files and `patch_d2.mpq`) into the new folder, replacing when asked. You can skip the `Language_*`, `documentation` and `save` folders.
4. Copy `Game.exe` and `Diablo II.exe` from `C:\Program Files (x86)\Diablo II\ProjectD2` into the new folder.

**Check the version.**

In your `Souls of Greed` folder:

- `Game.exe` must be about **60 KB** (61,440 bytes). If it's about 3.5 MB, it's still 1.14 and step 4 didn't work.
  This matters: the 1.14 `Game.exe` has the whole game built in and ignores the 1.13c DLLs, so the mod can't hook into it. The install script checks this file and stops if it's wrong.
- `D2Client.dll`, `D2Game.dll` and `D2Common.dll` must be there. (1.14 doesn't have them.)

**Video: Glide fullscreen.**

The mod is set up for the Glide renderer with Sven's wrapper (`glide3x.dll`, which came with D2SE in step 2, so there's nothing extra to download). Its home page is [svenswrapper.de](https://www.svenswrapper.de/english/) if you ever need it.

1. Run `glide-init.exe` in the `Souls of Greed` folder. Set: **windowed off**, **desktop resolution on**, **vsync on**, **keep aspect ratio off**. Click save. Keep aspect ratio off is what makes the picture fill a widescreen monitor (the game is drawn at 800x600 and stretched to fit).
2. The game has to be told to use Glide (Windows setting `VideoConfig\Render = 3`). The install script sets this, and the four Glide options above, for you.


---

