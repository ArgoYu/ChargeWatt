<div align="center">

# ChargeWatt

**See what your Mac battery is doing, right from the menu bar.**

Live power · Battery percentage · Temperature · Optional power modes

Built with Objective-C, AppKit, and IOKit. No Electron or third-party UI runtime.

</div>

## What it shows

ChargeWatt keeps your battery percentage and current power state in the menu bar. Open its compact menus for more detail.

| View | Information |
| --- | --- |
| Menu bar | Battery percentage, charging or discharge wattage, and connection status |
| Power Details | Net battery power, adapter input, adapter rating when available, and system load |
| Battery Health | Estimated health, temperature in °C and °F, charge capacity, design capacity, and cycle count |
| Power Mode | Hybrid, Power Supply Only, and Battery Only with the optional helper |

Readings refresh every two seconds. Plugging or unplugging the charger triggers a short transition animation. When power is connected without active charging, the menu bar says **Not Charging**.

## Build and run

You need macOS 13 or later and Apple's Xcode Command Line Tools. Hardware telemetry and advanced controls vary by Mac; this project has not been verified across all supported macOS versions or Mac models.

Install the build tools if needed:

```sh
xcode-select --install
```

Then clone and build:

```sh
git clone https://github.com/ArgoYu/ChargeWatt.git
cd ChargeWatt
zsh build.sh
open dist/ChargeWatt.app
```

The first build needs internet access to download the pinned SMC dependency. The script checks its SHA-256, compiles the app, and applies a local ad hoc signature. The app is not notarized.

For a permanent installation, move `dist/ChargeWatt.app` to Applications before enabling **Launch at Login**. The login entry records the app's current location.

## Everyday use

1. Click the ChargeWatt item in the macOS menu bar.
2. Open **Power Details** or **Battery Health** to inspect the readings.
3. Choose **Refresh Now** for an immediate update.
4. Enable **Launch at Login** if you want it to start automatically.

Basic monitoring works without installing the advanced helper.

### Understanding the numbers

- **Battery power** is net power entering or leaving the battery, calculated from reported voltage and signed current. It is not the charger's rated output.
- **Adapter input** and **system load** come from the Mac's power telemetry when available. Missing readings appear as a dash.
- **Battery health** is estimated from reported full-charge and design capacities. It may differ from macOS Battery Health.
- **Not Charging** means external power is connected but the battery is not actively charging. A full battery, system charging management, or the selected power mode can explain this state.

These are instantaneous sensor readings, so values fluctuate. They are not measurements of wall-socket power consumption.

## Optional advanced power modes

The helper enables device-dependent power-path controls:

| Mode | Intended behavior |
| --- | --- |
| Hybrid (System Default) | Restore the normal system-controlled power path |
| Power Supply Only | Request operation from external power without battery charging |
| Battery Only | Request battery operation while external power remains connected |

These controls use undocumented SMC keys. Behavior depends on the Mac and macOS version; the labels describe the requested mode rather than a guarantee for every device.

### Install the helper

Choose **Install Advanced Mode Helper…** in the app, or run:

```sh
zsh "dist/ChargeWatt.app/Contents/Resources/Install ChargeWatt Helper.command"
```

If you moved the app to Applications, use that app's `Contents/Resources` directory instead.

The installer asks for administrator authorization. It installs a helper and SMC executable under `/Library/PrivilegedHelperTools`, plus a sudoers file at `/etc/sudoers.d/chargewatt` allowing the fixed `hybrid`, `power`, `battery`, and `status` commands.

Battery Only requires more than 20% charge. While running, the app attempts to restore Hybrid at 20% or below and when quitting from a non-Hybrid mode. These safeguards depend on the app and helper continuing to work.

### Remove the helper

```sh
zsh "dist/ChargeWatt.app/Contents/Resources/Uninstall ChargeWatt Helper.command"
```

The uninstaller attempts to restore Hybrid, then removes the helper, SMC executable, and sudoers entry. To stop launching the app automatically, turn off **Launch at Login** before removing the app.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| `clang` is missing | Install Xcode Command Line Tools |
| First build cannot download SMC | Check access to `raw.githubusercontent.com`, then retry |
| Advanced modes are unavailable | Install the helper; normal monitoring does not need it |
| A reading shows a dash | That telemetry may be unavailable on your Mac |
| Signing reports a resource fork or Finder information | Try building to a local temporary directory: `zsh build.sh /private/tmp/ChargeWatt-build` |

## Project files

- `main.m` — menu bar UI, telemetry, animations, and login behavior.
- `build.sh` — dependency verification, compilation, app packaging, and local signing.
- `Info.plist` — application metadata.
- `chargewatt-helper.sh` — fixed power-mode commands and SMC readback checks.
- `install-helper.command` / `uninstall-helper.command` — optional helper setup and removal.

## Third-party component

The build uses the SMC executable distributed by [actuallymentor/battery](https://github.com/actuallymentor/battery), pinned to commit [`8288167`](https://github.com/actuallymentor/battery/tree/8288167d8bcfd396120a005ad3528a1e73904f2a). Its GPL v2 license is preserved in [SMC-LICENSE.txt](SMC-LICENSE.txt) and copied into the built app as `SMC-LICENSE.txt`.
