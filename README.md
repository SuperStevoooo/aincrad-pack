# Aincrad client pack

Players install this once in Prism Launcher. Every time they press Play, it checks this
repo and downloads whatever changed, so they're always on your latest client.

## Pushing an update (the only thing you normally do)

1. Build or get your new jar (for example `AincradUI-2.26.7+aincrad.57-mc26.2.jar`).
2. Drag the jar onto **UPDATE-PACK.bat** in this folder. You can drag several jars at once.
3. Wait for the green "Done" line. Players get it next time they press Play (allow about 5 minutes).

The script works out which mod the jar is from what's inside it, uploads it to the repo's
Releases page (big files can't go in normal git), points the pack at it and pushes.
The old version is swapped out on players' PCs automatically.

## Other changes

- **Add a mod from Modrinth**: ask Claude to add it (it writes a small `.pw.toml` file in `pack\mods`).
- **Add a config file or resource pack**: put it in `pack\config\...` or `pack\resourcepacks\...`
  the same way it sits in `.minecraft`, then double-click UPDATE-PACK.bat with nothing dragged on it.
- **Default settings**: `pack\options.txt` (controls, GUI 3x, FOV 100) and the files in `pack\config\` are only given to a player the first time. After that the player's own changes are kept, even when you update.
- **Remove a mod** (add-only rule: only if you really mean it): delete its `.pw.toml` in `pack\mods`,
  then double-click UPDATE-PACK.bat. It gets removed from players' PCs too.

## What's what

| Path | What it is |
|---|---|
| `pack\` | The pack itself (packwiz format). Players read this from GitHub. |
| `pack\mods\*.pw.toml` | One small file per mod: where to download it and its hash. |
| `UPDATE-PACK.bat` / `update-pack.ps1` | Your update button. |
| `player-files\Aincrad-Prism.zip` | The ready-made Prism instance players import (also on the Releases page as `player-setup`). |

Needs: Git and the GitHub CLI (`gh`), signed in once with `gh auth login`.
