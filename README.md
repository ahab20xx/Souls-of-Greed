# Souls of Greed

A Souls-like mod for classic **Diablo II: Lord of Destruction 1.13c**, where gold is your experience.

Souls of Greed runs from its **own copy** of Diablo II on your Desktop. Your normal Diablo II and Project Diablo 2 are never changed.

## What you need

- **Diablo II + Lord of Destruction**, installed from your Blizzard account.
- **Project Diablo 2**, installed into that same Diablo II folder (most people already have it). Its `ProjectD2` folder has the original patch 1.13c files the mod needs. You don't have to play PD2.
  - Don't have it? Get it at [projectdiablo2.com/download](https://projectdiablo2.com/download).
  - D2SE 2.2.0 installed into your Diablo II folder also works instead.

## Install (about 10 minutes)

1. **Copy your whole Diablo II folder** (usually `C:\Program Files (x86)\Diablo II`) and paste it on your **Desktop**. Rename the copy to **`Souls of Greed`**. Copy it, don't move it.
2. Download **`SoulsOfGreed.zip`** from the [newest release](https://github.com/ahab20xx/Souls-of-Greed/releases/latest).
3. Unzip it **into** your `Souls of Greed` folder. If Windows asks about files that already exist, choose **Replace the files in the destination**.
4. Double-click **`Install or Update Souls of Greed.bat`** and answer **Y** to its questions. It:
   - switches this copy to patch 1.13c, using the original 1.13c files from your Project Diablo 2 (or D2SE) folder. Every file is checked, so a modded file is never used. The old 1.14 files go into `backup_1.14`.
   - installs the newest Souls of Greed,
   - sets up Glide fullscreen and puts a **Souls of Greed** shortcut on your Desktop.
5. Play with the **Souls of Greed** shortcut (or `Start Souls of Greed.bat` in the folder). Leave the small black window open while you play. It closes by itself when you quit.

## Updating

Close the game and run **`Souls of Greed Updater.bat`**. It downloads the newest mod files and refreshes the Desktop shortcut.

## Removing

Run **`Uninstall Souls of Greed.bat`**, or just delete the `Souls of Greed` folder.

## Notes

- **Co-op:** use **Multiplayer → TCP/IP**. Don't use Battle.net from this folder.
- Your Souls of Greed characters are saved in `Souls of Greed\Save`. While the mod runs, the game is pointed at that folder, and your normal save setting is put back when you quit, so your other characters are never mixed in.
- If you changed `SoulsMod.ini`, an update replaces it. Your old one is kept in `backup_souls\previous_<date>`.
- If something goes wrong, send the developer a screenshot of the black window and the `SoulsMod.log` file from the folder.
