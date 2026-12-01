# ChargeWatt

A native macOS menu bar app that displays live battery charging power and refreshes every two seconds. Its menu also shows adapter input, system load, battery percentage, and a Launch at Login option.

## Build

```zsh
chmod +x build.sh
zsh build.sh
open dist/ChargeWatt.app
```

The menu bar shows net power at the battery. Instantaneous sensor readings fluctuate and will differ from the charger's rated power.

## Features

- Live battery wattage and always-visible battery percentage.
- Adapter input, system load, battery health, and temperature details.
- Charging transitions, compact English menus, and Launch at Login.
- Optional Hybrid, Power Only, and Battery Only modes through an administrator-installed helper.

## Requirements and advanced modes

Build on macOS with Xcode Command Line Tools (`xcode-select --install`). The build downloads a pinned SMC executable from [actuallymentor/battery](https://github.com/actuallymentor/battery/tree/8288167d8bcfd396120a005ad3528a1e73904f2a) and verifies its SHA-256. Its GPL v2 license is preserved in `SMC-LICENSE.txt` and in the built app.

To enable advanced modes, run `dist/ChargeWatt.app/Contents/Resources/Install ChargeWatt Helper.command`. This installs a root helper and restricted sudoers rules. Run `Uninstall ChargeWatt Helper.command` in the same directory to remove them and restore Hybrid mode. Basic monitoring does not require helper installation.

Power-path controls use undocumented, device-dependent SMC keys; support varies by Mac and macOS version. Readings are instantaneous estimates.
