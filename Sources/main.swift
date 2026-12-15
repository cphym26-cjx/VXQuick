import Carbon.HIToolbox
import Cocoa

func targetMode(_ m: CGDisplayMode, _ rate: Int, _ scale: Scale) -> Bool {
  Mode(
    width: m.width, height: m.height, pixelsWide: m.pixelWidth, pixelsHigh: m.pixelHeight,
    hz: m.refreshRate
  ).matches(rate, scale)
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
@MainActor final class Quick: NSObject, NSApplicationDelegate, NSMenuDelegate {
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
    case 5...7: select(Scale.allCases[Int(id)-5])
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
    menu.delegate = self
    menu.addItem(.separator())
    menu.addItem(withTitle: "显示缩放 · HiDPI", action: nil, keyEquivalent: "")
    for scale in Scale.allCases {
      let entry = menu.addItem(withTitle: scale.title, action: #selector(scaleClicked(_:)), keyEquivalent: "")
      entry.tag = scale.rawValue
      entry.target = self
      scales.append(entry)
    }
    menu.addItem(.separator())
    menu.addItem(withTitle: "刷新率", action: nil, keyEquivalent: "")
    let run = menu.addItem(withTitle: "170 Hz", action: #selector(applyNow), keyEquivalent: "")
    let reading = menu.addItem(withTitle: "120 Hz · 阅读", action: #selector(readMode), keyEquivalent: "")
    rates = [run, reading]
    for entry in rates { entry.target = self }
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
      (kVK_ANSI_1, scales[0], "1"), (kVK_ANSI_2, scales[1], "2"), (kVK_ANSI_3, scales[2], "3"),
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
    scaleLabels = scales.map { $0.title }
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
    pending?.cancel()
    _ = apply()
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
  var scaleLabels = [String]()
  var scales = [NSMenuItem]()
  var rates = [NSMenuItem]()
  var preferredScale: Scale {
    Scale(rawValue: UserDefaults.standard.integer(forKey: "scale")) ?? .full
  }
  var preferredRate: Int { UserDefaults.standard.integer(forKey: "rate") == 120 ? 120 : 170 }

  func currentSelection() -> (scale: Scale, rate: Int)? {
    let ids = connected()
    guard ids.count == 1, let id = ids.first, eligible(id),
      let m = CGDisplayCopyDisplayMode(id) else { return nil }
    for scale in Scale.allCases {
      for rate in [170,120] where targetMode(m, rate, scale) { return (scale, rate) }
    }
    return nil
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    let current = currentSelection()
    let ids = connected()
    let modes = ids.count == 1 && eligible(ids[0])
      ? CGDisplayCopyAllDisplayModes(ids[0], [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode]
      : nil
    for (entry, title) in zip(scales, scaleLabels) {
      entry.state = current?.scale.rawValue == entry.tag ? .on : .off
      entry.title = title
      if let modes, let scale = Scale(rawValue: entry.tag) {
        let available = [170,120].filter { rate in modes.contains { targetMode($0, rate, scale) } }
        if available.isEmpty { entry.title += "（未加载）" }
        else if available.count == 1 { entry.title += "（仅 " + String(available[0]) + " Hz）" }
      }
    }
    for (entry, rate) in zip(rates, [170,120]) { entry.state = current?.rate == rate ? .on : .off }
  }
  @objc func scaleClicked(_ sender: NSMenuItem) {
    if let scale = Scale(rawValue: sender.tag) { select(scale) }
  }
  func select(_ scale: Scale) {
    pending?.cancel()
    _ = apply(currentSelection()?.rate ?? preferredRate, scale)
  }
  @objc func applyNow() { changeRate(170) }
  @objc func readMode() { changeRate(120) }
  func changeRate(_ rate: Int) {
    pending?.cancel()
    _ = apply(rate, currentSelection()?.scale ?? preferredScale)
  }
  func confirm(_ scale: Scale, _ rate: Int) -> Bool {
    UserDefaults.standard.set(scale.rawValue, forKey: "scale")
    UserDefaults.standard.set(rate, forKey: "rate")
    report("\(scale.title) HiDPI · \(rate) Hz")
    return true
  }
  func apply(_ requested: Int? = nil, _ preset: Scale? = nil) -> Bool {
    let scale = preset ?? preferredScale
    let rate = requested ?? preferredRate
    let ids = connected()
    guard ids.count == 1, let id = ids.first else {
      report(ids.isEmpty ? "未连接目标外屏" : "检测到多个同型号外屏，已跳过")
      return false
    }
    guard eligible(id) else {
      report("镜像、旋转或未就绪，已跳过")
      return false
    }
    if let current = CGDisplayCopyDisplayMode(id), targetMode(current, rate, scale) {
      return confirm(scale, rate)
    }
    guard
      let modes = CGDisplayCopyAllDisplayModes(
        id, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode],
      let m = modes.first(where: { targetMode($0, rate, scale) })
    else {
      report("未找到 \(scale.rawValue)% · \(rate) Hz，请重连或重启 Mac")
      return false
    }
    guard eligible(id), CGDisplaySetDisplayMode(id, m, nil) == .success,
      let actual = CGDisplayCopyDisplayMode(id), targetMode(actual, rate, scale)
    else {
      report("切换未确认，请重试")
      return false
    }
    return confirm(scale, rate)
  }
}
let app = NSApplication.shared
if CommandLine.arguments.contains("--probe") {
  let ids = connected()
  guard ids.count == 1, let id = ids.first, eligible(id),
    let modes = CGDisplayCopyAllDisplayModes(id,
      [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode]
  else { exit(1) }
  for scale in Scale.allCases {
    let available = [170,120].filter { rate in modes.contains { targetMode($0,rate,scale) } }
    print(scale.title, available)
  }
  if let m = CGDisplayCopyDisplayMode(id) { print("Current",m.width,m.height,m.pixelWidth,m.refreshRate) }
  exit(0)
}
app.delegate = Quick.shared
app.run()
