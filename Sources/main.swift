import Cocoa
import ApplicationServices

// ─── Configuration ───────────────────────────────────────────────────
let cooldownMs: UInt64 = 120       // Minimum ms between haptic triggers (debounce)
let hoverWaveform: HapticBridge.Waveform = .subtleCollision   // Light tap on hover

// ─── Startup ─────────────────────────────────────────────────────────
print("""
╔═══════════════════════════════════════════════════╗
║  HapticHover for MX Master 4                      ║
║  System-wide haptic feedback on interactive UI     ║
╚═══════════════════════════════════════════════════╝
""")

// Check accessibility permissions
guard AccessibilityMonitor.checkPermissions() else {
    print("[Error] Accessibility permission required.")
    print("  Go to: System Settings > Privacy & Security > Accessibility")
    print("  Add this app to the list and re-launch.")
    exit(1)
}
print("[OK] Accessibility permissions granted")

// Connect to HapticWebPlugin
let bridge = HapticBridge()
let monitor = AccessibilityMonitor()

print("[OK] Connecting to HapticWebPlugin (wss://127.0.0.1:41443/ws)")
print("[OK] Monitoring mouse for interactive elements...")
print("")
print("Tip: Install HapticWebPlugin in Logi Options+ if not already installed.")
print("     Get it from: https://github.com/Fallstop/HapticWebPlugin/releases")
print("")

// ─── State ───────────────────────────────────────────────────────────
var lastTriggerTime: UInt64 = 0
var wasClickable = false

func nowMs() -> UInt64 {
    DispatchTime.now().uptimeNanoseconds / 1_000_000
}

// ─── Single Event Tap for both move + click ─────────────────────────
func setupEventTap() {
    // Listen for mouse movement only
    let eventMask: CGEventMask =
        (1 << CGEventType.mouseMoved.rawValue)

    guard let tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap,
        place: .headInsertEventTap,
        options: .listenOnly,
        eventsOfInterest: eventMask,
        callback: { _, _, event, _ in
            let location = event.location  // Already in top-left screen coords

            // Run the AX query off the event tap callback to avoid blocking it
            DispatchQueue.global(qos: .userInteractive).async {
                let isClickable = monitor.isClickableAt(point: location)

                // Only fire on the transition: non-clickable -> clickable
                if isClickable && !wasClickable {
                    let now = nowMs()
                    if now - lastTriggerTime > cooldownMs {
                        bridge.trigger(hoverWaveform)
                        lastTriggerTime = now
                    }
                }
                wasClickable = isClickable
            }

            return Unmanaged.passRetained(event)
        },
        userInfo: nil
    ) else {
        print("[Error] Could not create event tap.")
        print("  Grant Input Monitoring permission in:")
        print("  System Settings > Privacy & Security > Input Monitoring")
        exit(1)
    }

    let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
    CGEvent.tapEnable(tap: tap, enable: true)
    print("[OK] Event tap active (mouse move + click)")
}

// ─── Run ─────────────────────────────────────────────────────────────
setupEventTap()
RunLoop.main.run()
