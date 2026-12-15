# VXQuick

[简体中文](README.md) · [Latest release](https://github.com/cphym26-cjx/VXQuick/releases/latest) · [MIT](LICENSE)

Basic controls demo (v1.2.1) · [English](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-EN.mp4) / [中文](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-CN.mp4)

A small macOS menu bar utility for **Apple Silicon Macs paired with a ViewSonic VX2780-2K-PRO**. Reconnect the monitor to restore the last confirmed scale and refresh rate. Switch to 120 Hz for reading. Disconnecting cancels pending changes and leaves the built-in panel under macOS control.

| Shortcut | Action |
| --- | --- |
| Control + Option + Command + 1 / 2 / 3 | 200% / ~175% / ~150% |
| Control + Option + Command + D | Restore 170 Hz |
| Control + Option + Command + R | Select 120 Hz for reading |
| Control + Option + Command + ↑ / ↓ | Raise or lower hardware brightness by about 5 percentage points |

The **2K** menu also exposes these actions. The app interface is in Simplified Chinese.

## Build and run

Quit the old version before updating. The Apple Silicon ZIP is ad hoc signed and not notarized. macOS may block launch. You can also build from source below.

Check the **2K** menu or run the read-only command below after installing. Brackets list available refresh rates. An empty list means the mode is unavailable. The two new presets may require separate display configuration. Installing VXQuick alone does not create display modes.

```sh
/Applications/外屏快捷键.app/Contents/MacOS/VXQuick --probe
```

### Build from source

Use macOS 14 or later on Apple Silicon with Swift 6. Install the Command Line Tools with `xcode-select --install` if needed. A direct DisplayPort connection is recommended. Enable DDC/CI on the monitor for brightness control.

```sh
git clone https://github.com/cphym26-cjx/VXQuick.git
cd VXQuick
./build.sh
open build/外屏快捷键.app
```

The script runs offline tests and signs the bundle locally with an ad hoc signature. Launching immediately attempts to set the external mode. Quit before moving the app to Applications. Add it to Login Items if desired. To uninstall, quit, remove the login item and delete the app. The last hardware brightness setting persists.

## Display behavior

The default is 1280 × 720 HiDPI at 170 Hz. Optional modes are 1456 × 819 and 1712 × 963. Each requires an existing 2× HiDPI mode at the requested refresh rate. The app does not install display overrides. On one tested setup, 170 Hz used YCbCr 4:2:2 and 120 Hz used RGB. VXQuick selects a mode and refresh rate. The actual signal format depends on the Mac, cable, adapter and display. Launch, wake and reconnect restore the last confirmed combination.

## Troubleshooting

- Missing mode? Check the cable and available macOS modes. VXQuick never creates a virtual display or substitutes low-resolution 720p.
- Mirrored, rotated and ambiguous same-model setups skip mode changes. Brightness requires a single external display and private IOAVService APIs that may change in macOS updates. Avoid concurrent DDC utilities.
- If a shortcut is taken, use the menu. The app keeps status locally, with no network calls or keystroke logging.
- Run `./build.sh --test` for hardware-free checks. See [hardware validation](TESTING.md) before releasing.

Inspired by the monitor controls in [FreeDisplay](https://github.com/huberdf/FreeDisplay). VXQuick runs independently. This project is not affiliated with ViewSonic or Apple.
