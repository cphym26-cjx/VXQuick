let fast = Mode(width: 1280, height: 720, pixelsWide: 2560, pixelsHigh: 1440, hz: 170)
let reading = Mode(width: 1280, height: 720, pixelsWide: 2560, pixelsHigh: 1440, hz: 119.99)
precondition(fast.matches(170) && !fast.matches(120))
precondition(reading.matches(120) && !reading.matches(170))
precondition(
  !Mode(width: 1280, height: 720, pixelsWide: 1280, pixelsHigh: 720, hz: 170).matches(170))
precondition(
  !Mode(width: 2560, height: 1440, pixelsWide: 2560, pixelsHigh: 1440, hz: 170).matches(170))
precondition(
  !Mode(width: 1280, height: 720, pixelsWide: 2560, pixelsHigh: 1440, hz: 165).matches(165))
precondition(isTarget(23139, 37432, 0) == 1)
precondition(isTarget(23139, 37432, 1) == 0)
precondition(isTarget(23139, 37433, 0) == 0)
precondition(isTarget(0, 37432, 0) == 0)
precondition(brightnessStep(64, 100, 5) == 69)
precondition(brightnessStep(69, 100, -5) == 64)
precondition(brightnessStep(98, 100, 5) == 100)
precondition(brightnessStep(1, 100, -5) == 0)
precondition(brightnessStep(100, 200, 5) == 110)
for (scale, w, h) in [(Scale.medium, 1456, 819), (.compact, 1712, 963)] {
  for rate in [120, 170] {
    let m = Mode(width: w, height: h, pixelsWide: w*2, pixelsHigh: h*2, hz: Double(rate))
    precondition(m.matches(rate, scale))
    precondition(!m.matches(rate))
    precondition(!m.matches(290-rate, scale))
    precondition(!Mode(width:w,height:h,pixelsWide:w,pixelsHigh:h,hz:Double(rate)).matches(rate,scale))
  }
}
print("30 checks passed")
