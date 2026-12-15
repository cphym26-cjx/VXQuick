struct Mode {
  let width, height, pixelsWide, pixelsHigh: Int
  let hz: Double

  func matches(_ rate: Int) -> Bool {
    (rate == 170 || rate == 120) && width == 1280 && height == 720
      && pixelsWide == 2560 && pixelsHigh == 1440 && abs(hz - Double(rate)) < 0.05
  }
}
