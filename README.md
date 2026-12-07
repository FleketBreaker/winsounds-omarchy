# Winsounds for Omarchy

Every time you log in to Omarchy, Winsounds picks a historical Windows version (3.1 through 7, including betas such as NT 5.0 and Windows 2000 Beta 3) and plays its startup sound. When you shut down or reboot, it plays the shutdown sound of that same version.

A bar icon opens a panel where you can preview every startup and shutdown sound, pin one version or go back to random, play a random startup ("Surprise"), change the volume and turn the sounds on or off.

![The Winsounds panel](preview.png)

## Sounds and trademarks

- **No sound files are included.** This repository contains only code, a catalog and documentation. During setup, Winsounds downloads the sounds from third-party collections listed in [`catalog/CATALOG.md`](catalog/CATALOG.md) and checks each file against the SHA-256 recorded in the catalog.
- **The sounds belong to Microsoft.** They are not covered by this project's license, and the third-party collections they come from do not grant a license either. You download and use them at your own discretion.
- **This is not an official product.** Winsounds is not affiliated with, endorsed by or sponsored by Microsoft. Windows is a trademark of Microsoft Corporation. The bar icon is a generic grid from the Nerd Fonts Material Design set, not a Microsoft logo.

## Install

### From the Omarchy plugin marketplace

1. Install **Winsounds** from the marketplace. That adds the bar icon only.
2. Click the icon and press **Set up**. This installs the `winsounds` command, the startup hook and the shutdown service, and downloads the sounds. It takes a few seconds.

To do step 2 from a terminal instead:

```bash
~/.config/omarchy/plugins/fleketbreaker.winsounds/install.sh
winsounds doctor
```

If the panel later shows **Set up** again, a plugin update changed the command or the catalog; press it once more to apply the update.

### From a clone of this repository

```bash
git clone https://github.com/FleketBreaker/winsounds-omarchy.git
cd winsounds-omarchy
./install.sh
winsounds doctor
```

Run it as your normal user, not with sudo. Running it again is safe: it keeps your settings and reuses valid downloads. If a download fails, retry with `winsounds fetch`.

## Use

Click the grid icon on the right of the bar:

- The header shows the version that played in this session, and the switch turns the sounds on or off.
- **Volume** sets the playback volume.
- **Surprise** plays the startup sound of a random version without changing your session.
- In the list, ▶ previews the startup sound, ⏻ previews the shutdown sound, and clicking a name pins that version. **Random** returns to the rotation. A check mark shows the active choice.

The panel also opens with `omarchy-shell fleketbreaker.winsounds toggle`, for example from a key binding.

The same actions from a terminal:

| Action | Command |
| --- | --- |
| List versions and their ids | `winsounds list` |
| Preview a sound | `winsounds preview winxp startup` or `winsounds preview winxp shutdown` |
| Pin a version | `winsounds set winxp` |
| Back to random | `winsounds set random` |
| Random startup sound | `winsounds surprise` |
| Volume (0 to 1) | `winsounds volume 0.5` |
| Turn off or on | `winsounds off` or `winsounds on` |
| Show the current session and settings | `winsounds status` |
| Check the installation | `winsounds doctor` |

A pinned or random choice applies from the next login. Vista Ultimate Extras Glass, Pearl and Tinker can only be pinned; they use the Vista startup sound.

### Settings file

`~/.config/winsounds/config` also accepts `TIERS` (which kinds of versions enter the rotation), `PLAY_ON_LOGOUT=1` (also play on logout) and `SHUTDOWN_FALLBACK=silent` (stay silent when a version has no authentic shutdown sound; the default `family` uses the closest version of the same family).

### Shutdown sound limits

Winsounds plays the shutdown sound when logind announces an orderly shutdown or reboot (from the Omarchy menu, a terminal or the power button), before audio outputs disconnect. This can add a few seconds to shutdown. A power cut, a forced power-off or a shutdown from a TTY without a graphical session can stay silent. Each attempt is logged:

```bash
journalctl --user -b -1 -u winsounds-shutdown.service
```

## Dependencies

Nothing to install on a standard Omarchy system. Winsounds uses only tools Omarchy already ships: `bash`, coreutils (`install`, `sha256sum`, `timeout`, `mktemp`), `flock`, `curl`, systemd (`systemctl`, `busctl`, `systemd-inhibit`), `gdbus`, PipeWire (`pw-play`, `pactl`, `wpctl`) and omarchy-shell. Setup needs internet access to download the sounds. `install.sh` checks each tool before changing anything.

## Uninstall

```bash
~/.config/omarchy/plugins/fleketbreaker.winsounds/uninstall.sh
```

(or `./uninstall.sh` from a clone). It stops and removes the shutdown service, the startup hook, the `winsounds` command and the bar plugin. It keeps the downloaded sounds, the catalog and your settings; `uninstall.sh --purge` also offers to delete them and asks before doing so.

Removing only the plugin with `omarchy plugin remove fleketbreaker.winsounds` leaves the sounds working at login and shutdown; run `uninstall.sh` first to remove everything.

## Project files

| Path | Contents |
| --- | --- |
| `manifest.json`, `BarWidget.qml`, `i18n/` | The omarchy-shell bar plugin |
| `bin/winsounds` | The command; the panel calls it for every action |
| `hooks/post-boot.d/50-winsounds` | Omarchy `post-boot` hook that plays the startup sound |
| `systemd/winsounds-shutdown.service` | User service that plays the shutdown sound |
| `catalog/` | Catalog of versions, source URLs and SHA-256 checksums (no audio) |
| `tests/` | Isolated tests for the command's JSON output |
| `docs/` | Specification, decisions and progress log (in Spanish) |

## License

The code and documentation are released under the [MIT License](LICENSE). The license does not cover the Windows sounds; see [Sounds and trademarks](#sounds-and-trademarks).
