#pragma once
#include "Profile.h"
// Call on a serial background queue. Zero reads without changing brightness.
int changeLight(int delta);
