enum Scale: Int, CaseIterable {
  case full = 200, medium = 175, compact = 150

  var width: Int {
    switch self {
    case .full: 1280
    case .medium: 1456
    case .compact: 1712
    }
  }
  var height: Int { width * 9 / 16 }
  var title: String { (self == .full ? "" : "约 ") + "\(rawValue)% · \(width)×\(height)" }
}

struct Mode {
  let width, height, pixelsWide, pixelsHigh: Int
  let hz: Double

  func matches(_ rate: Int, _ scale: Scale = .full) -> Bool {
    (rate == 170 || rate == 120) && width == scale.width && height == scale.height
      && pixelsWide == width * 2 && pixelsHigh == height * 2 && abs(hz - Double(rate)) < 0.05
  }
}
