// The menu items Blood's own menu bar does not have. A click writes the item's number into a pipe,
// which wakes the window loop. `chosen` in state.blood says what each number does.
#import <AppKit/AppKit.h>
#include <fcntl.h>
#include <unistd.h>

int32_t lyla_menu_open(void);
int32_t lyla_menu_take(void);
void lyla_wake(void);
void lyla_picture(const uint8_t *name, size_t name_length, uint8_t *rgba, size_t length, uint64_t side);

static int g_pipe[2] = { -1, -1 };

/// Wakes the window loop. 255 is no item.
void lyla_wake(void) {
    uint8_t nothing = 255;
    (void)write(g_pipe[1], &nothing, 1);
}

@interface LylaMenu : NSObject
@end
@implementation LylaMenu
- (void)choose:(NSMenuItem *)item {
    uint8_t number = (uint8_t)item.tag;
    (void)write(g_pipe[1], &number, 1);
}
@end

static LylaMenu *g_target;

static NSMenuItem *item(NSString *title, NSString *key, NSInteger number) {
    NSMenuItem *made = [[NSMenuItem alloc] initWithTitle:title action:@selector(choose:) keyEquivalent:key];
    made.target = g_target;
    made.tag = number;
    return made;
}

static NSMenuItem *shifted(NSMenuItem *made) {
    made.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagShift;
    return made;
}

static NSMenu *add_menu(NSMenu *bar, NSString *title, NSInteger at) {
    NSMenuItem *top = [[NSMenuItem alloc] init];
    top.submenu = [[NSMenu alloc] initWithTitle:title];
    [bar insertItem:top atIndex:at];
    return top.submenu;
}

/// Adds the items once the window has made the menu bar. Gives the end of the pipe to watch, or -1.
int32_t lyla_menu_open(void) {
    NSMenu *bar = NSApp.mainMenu;
    if (g_pipe[0] >= 0) return g_pipe[0];
    if (bar.numberOfItems < 4 || pipe(g_pipe) != 0) return -1;
    for (int i = 0; i < 2; i++) {
        fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
        fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
    }
    g_target = [[LylaMenu alloc] init];

    // Blood's order is the app, Edit, View and Window.
    NSMenu *app = [bar itemAtIndex:0].submenu;
    NSMenu *view = [bar itemAtIndex:2].submenu;
    [app insertItemWithTitle:@"About Lyla" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@"" atIndex:0];
    [app insertItem:NSMenuItem.separatorItem atIndex:1];
    [app insertItem:item(@"Settings…", @",", 5) atIndex:2];
    [app insertItem:NSMenuItem.separatorItem atIndex:3];

    NSArray<NSString *> *pages = @[@"Talk", @"Chat", @"Agents", @"Notes", @"Journal"];
    for (NSUInteger i = 0; i < pages.count; i++) {
        [view insertItem:item(pages[i], [NSString stringWithFormat:@"%lu", i + 1], (NSInteger)i) atIndex:(NSInteger)i];
    }
    [view insertItem:item(@"Conversations", @"b", 11) atIndex:(NSInteger)pages.count];
    [view insertItem:NSMenuItem.separatorItem atIndex:(NSInteger)pages.count + 1];

    NSMenu *file = add_menu(bar, @"File", 1);
    // The first two have T3 Chat's keys.
    [file addItem:shifted(item(@"New Chat", @"o", 9))];
    [file addItem:item(@"Search Chats", @"k", 10)];
    [file addItem:NSMenuItem.separatorItem];
    [file addItem:item(@"New Note", @"n", 12)];
    [file addItem:shifted(item(@"New Agent", @"n", 6))];
    [file addItem:item(@"Talk to Lyla", @"l", 7)];

    NSMenu *help = add_menu(bar, @"Help", bar.numberOfItems);
    [help addItem:item(@"Lyla on the Web", @"", 8)];
    NSApp.helpMenu = help;

    // The window opens where it was left.
    for (NSWindow *window in NSApp.windows) {
        if (window.styleMask & NSWindowStyleMaskResizable) {
            [window setFrameUsingName:@"Lyla"];
            [window setFrameAutosaveName:@"Lyla"];
            break;
        }
    }
    return g_pipe[0];
}

/// The next clicked item, or -1.
int32_t lyla_menu_take(void) {
    uint8_t number = 0;
    return read(g_pipe[0], &number, 1) == 1 ? number : -1;
}

/// Draws a picture from the app into `rgba`, without the alpha multiplied in, as Blood wants its
/// pictures. An empty name is the app's icon.
void lyla_picture(const uint8_t *name, size_t name_length, uint8_t *rgba, size_t length, uint64_t side) {
    if (length < side * side * 4) return;
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef into = CGBitmapContextCreate(rgba, side, side, 8, side * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!into) return;
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:into flipped:NO];
    NSImage *picture = NSApp.applicationIconImage;
    if (name_length) {
        NSString *file = [[NSString alloc] initWithBytes:name length:name_length encoding:NSUTF8StringEncoding];
        NSString *path = [NSBundle.mainBundle pathForResource:file ofType:@"svg"];
        picture = path ? [[NSImage alloc] initWithContentsOfFile:path] : nil;
    }
    [picture drawInRect:NSMakeRect(0, 0, side, side)];
    [NSGraphicsContext restoreGraphicsState];
    CGContextRelease(into);
    for (size_t at = 0; at < side * side * 4; at += 4) {
        uint32_t alpha = rgba[at + 3];
        if (alpha == 0 || alpha == 255) continue;
        for (int part = 0; part < 3; part++) rgba[at + part] = (uint8_t)MIN(255u, rgba[at + part] * 255u / alpha);
    }
}
