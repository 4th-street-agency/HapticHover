# HapticHover

System-wide haptic feedback for the Logitech MX Master 4 on macOS. Get a subtle tactile pulse on your mouse whenever you hover over a clickable UI element: buttons, links, checkboxes, tabs, text fields, sliders, menu items, and more.

Works across all apps, including web browsers.

## How It Works

1. A `CGEventTap` intercepts every `mouseMoved` event at the system level
2. The macOS Accessibility API (`AXUIElementCopyElementAtPosition`) identifies the UI element under the cursor
3. The element (and up to 5 ancestors) are checked for clickable roles, subroles, role descriptions, and action support
4. On the transition from a non-clickable to a clickable element, a haptic waveform is sent to the MX Master 4 via the [HapticWebPlugin](https://github.com/Fallstop/HapticWebPlugin) WebSocket API

## Prerequisites

- **macOS 13+**
- **Logitech MX Master 4** connected via Bluetooth or USB
- **Logi Options+** installed
- **HapticWebPlugin** installed in Logi Options+ (see below)
- **Swift 5.9+** (included with Xcode 15+)

## Install HapticWebPlugin

The HapticWebPlugin bridges the gap between your code and the MX Master 4's haptic motor. Install it one of two ways:

**Option A: Logi Marketplace**
Open Logi Options+ and browse the Plugin Marketplace for "Haptic Web Plugin."

**Option B: Manual install**
1. Download `HapticWeb.lplug4` from [HapticWebPlugin releases](https://github.com/Fallstop/HapticWebPlugin/releases)
2. Extract it to the plugin directory:
   ```bash
   unzip -o HapticWeb.lplug4 -d ~/Library/Application\ Support/Logi/LogiPluginService/Plugins/HapticWeb
   ```
3. Restart LogiPluginService:
   ```bash
   killall LogiPluginService && open /Applications/Utilities/LogiPluginService.app
   ```
4. Verify it's running:
   ```bash
   curl -sk https://127.0.0.1:41443/
   ```

## Build and Run

```bash
./run.sh
```

Or manually:

```bash
swift build -c release
.build/release/HapticHover
```

On first launch, macOS will prompt you for two permissions:

- **Accessibility** (System Settings > Privacy & Security > Accessibility)
- **Input Monitoring** (System Settings > Privacy & Security > Input Monitoring)

Grant both, then relaunch.

## Stop and Restart

Press `Ctrl+C` to stop, then `./run.sh` to restart.

## Configuration

Edit the constants at the top of `Sources/main.swift`:

| Setting | Default | Description |
|---------|---------|-------------|
| `cooldownMs` | `120` | Minimum milliseconds between haptic triggers (debounce) |
| `hoverWaveform` | `.subtleCollision` | Waveform fired when entering a clickable element |

### Available Waveforms

**Precision:** `sharpCollision`, `dampCollision`, `subtleCollision`, `dampStateChange`
**Progress:** `sharpStateChange`, `mad`, `completed`, `firework`, `happyAlert`, `wave`, `angryAlert`, `square`
**Events:** `knock`, `ringing`, `jingle`

## Architecture

```
Sources/
  main.swift                 # Entry point, CGEventTap setup, state machine
  AccessibilityMonitor.swift # AX API queries with parent-tree walking
  HapticBridge.swift         # WebSocket connection to HapticWebPlugin
```

## Credits

- [HapticWebPlugin](https://github.com/Fallstop/HapticWebPlugin) by Jasper M-W for exposing the MX Master 4 haptic API
- Built with the macOS Accessibility and Quartz Event Services frameworks

## License

MIT
