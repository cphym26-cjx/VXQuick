#include "Light.h"
#include <CoreGraphics/CoreGraphics.h>
#include <IOKit/IOKitLib.h>
#include <unistd.h>
// Private Apple Silicon IOKit interface. Monitor control uses DDC/CI VCP 0x10.
extern CFTypeRef IOAVServiceCreateWithService(CFAllocatorRef, io_service_t);
extern int IOAVServiceReadI2C(CFTypeRef, unsigned, unsigned, void *, unsigned);
extern int IOAVServiceWriteI2C(CFTypeRef, unsigned, unsigned, void *, unsigned);
static int targetOnly(void) {
  CGDirectDisplayID ids[32];
  uint32_t n = 0;
  int count = 0;
  if (CGGetOnlineDisplayList(32, ids, &n))
    return 0;
  for (uint32_t i = 0; i < n; i++) {
    if (CGDisplayIsBuiltin(ids[i]))
      continue;
    if (!isTarget(CGDisplayVendorNumber(ids[i]), CGDisplayModelNumber(ids[i]),
                  0))
      return 0;
    count++;
  }
  return count == 1;
}
static int sendPacket(CFTypeRef s, unsigned char *p, int len) {
  p[len - 1] = 0x6e ^ 0x51;
  for (int i = 0; i < len - 1; i++)
    p[len - 1] ^= p[i];
  return IOAVServiceWriteI2C(s, 0x37, 0x51, p, len) == 0;
}
static int readLight(CFTypeRef s, int *max) {
  for (int k = 0; k < 3; k++) {
    unsigned char p[] = {0x82, 1, 16, 0}, r[12] = {0};
    if (k)
      usleep(90000);
    if (!sendPacket(s, p, 4))
      continue;
    usleep(60000);
    if (IOAVServiceReadI2C(s, 0x37, 0x51, r, 12) || r[0] != 0x6e || r[2] != 2 ||
        r[3] || r[4] != 16)
      continue;
    unsigned char checksum = 0x50;
    for (int j = 0; j < 11; j++)
      checksum ^= r[j];
    if (checksum || r[1] != 0x88)
      continue;
    *max = r[6] * 256 + r[7];
    int v = r[8] * 256 + r[9];
    if (*max > 0 && v <= *max)
      return v;
  }
  return -1;
}
int changeLight(int delta) {
  if (delta != 0 && delta != 5 && delta != -5)
    return -1;
  if (!targetOnly())
    return -2;
  io_iterator_t it;
  io_service_t entry;
  CFTypeRef s = NULL;
  int n = 0;
  if (IOServiceGetMatchingServices(0, IOServiceMatching("DCPAVServiceProxy"),
                                   &it))
    return -1;
  while ((entry = IOIteratorNext(it))) {
    CFTypeRef loc =
        IORegistryEntryCreateCFProperty(entry, CFSTR("Location"), NULL, 0);
    if (loc && CFEqual(loc, CFSTR("External")) && ++n == 1)
      s = IOAVServiceCreateWithService(NULL, entry);
    if (loc)
      CFRelease(loc);
    IOObjectRelease(entry);
  }
  IOObjectRelease(it);
  if (!s)
    return -1;
  int max = 0, v = n == 1 ? readLight(s, &max) : -1;
  if (v >= 0 && delta) {
    int next = brightnessStep(v, max, delta);
    unsigned char p[] = {0x84, 3, 16, next >> 8, next, 0};
    if (!targetOnly() || !sendPacket(s, p, 6))
      v = -1;
    else {
      usleep(120000);
      v = readLight(s, &max);
    }
  }
  CFRelease(s);
  return v < 0 ? -1 : (100 * v + max / 2) / max;
}
