import Carbon.HIToolbox
import Cocoa

func targetMode(_ m: CGDisplayMode, _ rate: Int) -> Bool {
  Mode(
    width: m.width, height: m.height, pixelsWide: m.pixelWidth, pixelsHigh: m.pixelHeight,
    hz: m.refreshRate
  ).matches(rate)
}
func matches(_ id: CGDirectDisplayID) -> Bool {
  CGDisplayIsOnline(id) != 0
    && isTarget(CGDisplayVendorNumber(id), CGDisplayModelNumber(id), Int32(CGDisplayIsBuiltin(id)))
      != 0
}
func connected() -> [CGDirectDisplayID] {
  var list = [CGDirectDisplayID](repeating: 0, count: 32)
  var n: UInt32 = 0
  guard CGGetOnlineDisplayList(32, &list, &n) == .success else { return [] }
  return list.prefix(Int(n)).filter(matches)
}
func eligible(_ id: CGDirectDisplayID) -> Bool {
  matches(id) && CGDisplayIsActive(id) != 0 && CGDisplayIsInMirrorSet(id) == 0
    && CGDisplayRotation(id) == 0
}
@MainActor final class Quick: NSObject, NSApplicationDelegate {
  static let shared = Quick()
  var refs = [EventHotKeyRef]()
  let queue = DispatchQueue(label: "local.vx2780.light")
  let light = NSMenuItem(title: "外屏硬件亮度", action: nil, keyEquivalent: "")
  var generation = 0
  func adjust(_ delta: Int32) {
    let token = generation
    queue.async { [self] in
      let value = changeLight(delta)
      DispatchQueue.main.async { [weak self] in
        guard let self, token == self.generation else { return }
        let title =
          value >= 0
          ? "外屏亮度  \(value)%" : (value == -2 ? "请单独连接 VX2780-2K-PRO" : "亮度读取失败，请检查 DDC/CI")
        self.light.title = title
        UserDefaults.standard.set(Int(value), forKey: "light")
        if delta != 0 {
          self.item.button?.title = value >= 0 ? "☀︎ \(value)%" : "2K !"
          self.reset?.cancel()
          self.reset = Task {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { self.item.button?.title = "2K" }
          }
        }
      }
    }
  }
  var reset: Task<Void, Never>?
  @objc func up() { adjust(5) }
  @objc func down() { adjust(-5) }
  func invoke(_ id: UInt32) {

    switch id {
    case 1: applyNow()
    case 2: up()
    case 3: down()
    case 4: readMode()
    default: break
    }
  }
  var item: NSStatusItem!
  var known = [CGDirectDisplayID]()
  var pending: Task<Void, Never>?
  let status = NSMenuItem(title: "", action: nil, keyEquivalent: "")

  func report(_ message: String) {

    UserDefaults.standard.set(message, forKey: "status")
    status.title = message
    item.button?.toolTip = "VX2780-2K-PRO · " + message
    NSLog("%@", message)
  }
  func applicationDidFinishLaunching(_ note: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "2K"
    let menu = NSMenu()
    menu.addItem(withTitle: "VX2780-2K-PRO", action: nil, keyEquivalent: "")
    menu.addItem(status)
    let run = menu.addItem(
      withTitle: "恢复 2× HiDPI · 170 Hz", action: #selector(applyNow), keyEquivalent: "")
    run.target = self
    let reading = menu.addItem(
      withTitle: "阅读模式 · 2× HiDPI · 120 Hz", action: #selector(readMode), keyEquivalent: "")
    reading.target = self
    menu.addItem(.separator())
    menu.addItem(light)
    let brighter = menu.addItem(withTitle: "调亮 5%", action: #selector(up), keyEquivalent: "")
    let dimmer = menu.addItem(withTitle: "调暗 5%", action: #selector(down), keyEquivalent: "")
    brighter.target = self
    dimmer.target = self
    menu.addItem(.separator())
    menu.addItem(
      withTitle: "退出外屏快捷键", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
    item.menu = menu
    var event = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let installed = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, e, _ in
        var key = EventHotKeyID()
        guard let e,
          GetEventParameter(
            e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr, key.signature == 0x5658_4350
        else { return OSStatus(eventNotHandledErr) }
        let id = key.id
        Task { @MainActor in Quick.shared.invoke(id) }
        return noErr
      }, 1, &event, nil, nil)
    var codes = [Int(installed)]
    for (index, config) in [
      (kVK_ANSI_D, run, "D"), (kVK_UpArrow, brighter, "↑"), (kVK_DownArrow, dimmer, "↓"),
      (kVK_ANSI_R, reading, "R"),
    ].enumerated() {
      var hot: EventHotKeyRef?
      guard installed == noErr else {
        config.1.title += "（快捷键不可用）"
        continue
      }
      let result = RegisterEventHotKey(
        UInt32(config.0), UInt32(controlKey | optionKey | cmdKey),
        EventHotKeyID(signature: 0x5658_4350, id: UInt32(index + 1)), GetApplicationEventTarget(),
        0, &hot)
      codes.append(Int(result))
      if let hot, installed == noErr && result == noErr {
        refs.append(hot)
        config.1.title += "    ⌃⌥⌘" + config.2
      } else {
        config.1.title += "（快捷键不可用）"
      }
    }
    UserDefaults.standard.set(codes, forKey: "registration")
    adjust(0)
    NotificationCenter.default.addObserver(
      self, selector: #selector(changed), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    known = connected()
    if !apply() { schedule() }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    applyNow()
    return true
  }
  // Ignore mode-only notifications so manual reading mode survives.
  @objc func changed() {
    let next = connected()
    if known != next {
      known = next
      schedule()
    }
  }
  @objc func wake() {
    known = connected()
    schedule()
  }
  func schedule() {
    pending?.cancel()
    generation += 1
    light.title = "外屏硬件亮度"
    guard !known.isEmpty else {
      report("外屏已断开 · 内屏保持原设置")
      return
    }
    pending = Task {
      for delay in [1200, 2400, 4000] {
        do { try await Task.sleep(for: .milliseconds(delay)) } catch { return }
        if apply() {
          adjust(0)
          return
        }
      }
    }
  }
  @objc func applyNow() {
    pending?.cancel()
    _ = apply()
  }
  @objc func readMode() {
    pending?.cancel()
    _ = apply(120)
  }
  func apply(_ rate: Int = 170) -> Bool {
    let ids = connected()
    guard ids.count == 1, let id = ids.first else {
      report(ids.isEmpty ? "未连接目标外屏" : "检测到多个同型号外屏，已跳过")
      return false
    }
    guard eligible(id) else {
      report("镜像、旋转或未就绪，已跳过")
      return false
    }
    if let current = CGDisplayCopyDisplayMode(id), targetMode(current, rate) {
      report("已就绪 · 1280×720 HiDPI · \(rate) Hz")
      return true
    }
    guard
      let modes = CGDisplayCopyAllDisplayModes(
        id, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode],
      let m = modes.first(where: { targetMode($0, rate) })
    else {
      report("当前连接不支持目标模式")
      return false
    }
    guard eligible(id), CGDisplaySetDisplayMode(id, m, nil) == .success,
      let actual = CGDisplayCopyDisplayMode(id), targetMode(actual, rate)
    else {
      report("切换未确认，请重试")
      return false
    }
    report("已恢复 · 1280×720 HiDPI · \(rate) Hz")
    return true
  }
}
let app = NSApplication.shared
app.delegate = Quick.shared
app.run()
