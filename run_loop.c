// The one thing Blood cannot reach: a constant that names the default run loop mode.
#include <CoreFoundation/CoreFoundation.h>

void lyla_run_loop(double seconds);
void lyla_run_loop(double seconds) { CFRunLoopRunInMode(kCFRunLoopDefaultMode, seconds, false); }
