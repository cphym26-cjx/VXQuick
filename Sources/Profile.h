#pragma once
#define VX_VENDOR 23139
#define VX_PRODUCT 37432
static inline int isTarget(unsigned vendor, unsigned product, int builtIn) {
  return !builtIn && vendor == VX_VENDOR && product == VX_PRODUCT;
}
static inline int brightnessStep(int value, int maximum, int percent) {
  int next = value + (percent * maximum + (percent > 0 ? 50 : -50)) / 100;
  return next < 0 ? 0 : next > maximum ? maximum : next;
}
