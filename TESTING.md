# 真机验证 / Hardware validation

Run `./build.sh` first. Use one supported external display. Record the original mode, brightness and built-in display settings before launching. A mode change can briefly blank the external screen.

1. **启动 / Launch** — Verify the 2K menu appears. Check 1280 × 720 at 170 Hz rendered at 2560 × 1440 with `system_profiler SPDisplaysDataType`.
2. **切换 / Switch** — Press ⌃⌥⌘R, verify 120 Hz, then press ⌃⌥⌘D and verify 170 Hz. Check the menu equivalents separately.
3. **亮度 / Brightness** — Starting between 10% and 90%, press ⌃⌥⌘↑ and then ⌃⌥⌘↓. Confirm both readings on the monitor and restore the initial value if needed.
4. **插拔 / Reconnect** — Unplug the display. Check the built-in mode against the baseline and verify the controls skip the missing monitor. Reconnect and verify 170 Hz. Repeat after sleep.
5. **退出 / Quit** — Quit from the menu and verify shortcuts are released. Restore your original settings.

For 1.3, start the launch test with default preferences. Run
`build/外屏快捷键.app/Contents/MacOS/VXQuick --probe` to list supported rates.
Use ⌃⌥⌘1/2/3 at each rate and check the reported logical and 2× backing sizes.
An unavailable combination should leave both the display and saved settings unchanged.
Repeat step 4 after selecting a non-default combination and expect that combination to persist.
