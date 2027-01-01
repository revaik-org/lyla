// The large text box: a real macOS text view over the window, because Blood 0.0.25 has none that wraps
// on the Mac. The page leaves room for it, and `pen` in main.blood puts it there after each frame.
#import <AppKit/AppKit.h>

void lyla_wake(void); // in menu.m

void lyla_pen_place(double x, double y, double w, double h, int32_t sheet);
void lyla_pen_hide(void);
void lyla_pen_write(const uint8_t *text, size_t length, const uint8_t *hint, size_t hint_length);
void lyla_pen_focus(void);
void lyla_pen_leave(void);
void lyla_pen_mark(int32_t mark);
int64_t lyla_pen_changed(void);
void lyla_pen_read(uint8_t *into, size_t length);
int32_t lyla_pen_sent(void);
double lyla_pen_height(void);

static NSColor *ink(uint32_t rgb) {
    return [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}

@interface LylaPen : NSTextView
@property(copy) NSString *hint;
/// A note or a day of the journal, where Enter starts a new line. In a message it sends.
@property BOOL sheet;
@end

static LylaPen *g_pen;
static NSScrollView *g_scroll;
static NSView *g_page; // Blood's own view, behind this one
static BOOL g_changed, g_sent;

static NSDictionary *plain(void) {
    NSMutableParagraphStyle *lines = [[NSMutableParagraphStyle alloc] init];
    lines.minimumLineHeight = lines.maximumLineHeight = g_pen.sheet ? 26 : 24;
    return @{ NSFontAttributeName: [NSFont systemFontOfSize:16], NSForegroundColorAttributeName: ink(0xf3f1ec), NSParagraphStyleAttributeName: lines };
}

/// Shows Markdown as it will read, with its marks still there.
static void dress(void) {
    NSTextStorage *text = g_pen.textStorage;
    NSRange all = NSMakeRange(0, text.length);
    g_pen.typingAttributes = plain();
    [text beginEditing];
    [text setAttributes:plain() range:all];
    if (g_pen.sheet) {
        NSFont *serif = [NSFont fontWithDescriptor:[[NSFont systemFontOfSize:21 weight:NSFontWeightMedium].fontDescriptor fontDescriptorWithDesign:NSFontDescriptorSystemDesignSerif] size:21];
        NSFont *slant = [NSFont fontWithDescriptor:[[NSFont systemFontOfSize:16].fontDescriptor fontDescriptorWithSymbolicTraits:NSFontDescriptorTraitItalic] size:16];
        NSArray *looks = @[
            @[@"^#{1,6}[ \\t].*$", @{ NSFontAttributeName: serif }],
            @[@"\\*\\*[^*\\n]+\\*\\*", @{ NSFontAttributeName: [NSFont boldSystemFontOfSize:16] }],
            @[@"(?<![*\\w])\\*[^*\\s][^*\\n]*\\*(?!\\*)", @{ NSFontAttributeName: slant }],
            @[@"`[^`\\n]+`", @{ NSFontAttributeName: [NSFont monospacedSystemFontOfSize:14.5 weight:NSFontWeightRegular] }],
            @[@"^>.*$", @{ NSForegroundColorAttributeName: ink(0xa09d96) }],
            @[@"^#{1,6}(?=[ \\t])|\\*\\*|^[ \\t]*(?:[-*+]|\\d+[.)])(?=[ \\t])", @{ NSForegroundColorAttributeName: ink(0xff6b2c) }],
        ];
        for (NSArray *look in looks) {
            NSRegularExpression *find = [NSRegularExpression regularExpressionWithPattern:look[0] options:NSRegularExpressionAnchorsMatchLines error:nil];
            [find enumerateMatchesInString:text.string options:0 range:all usingBlock:^(NSTextCheckingResult *hit, NSMatchingFlags flags, BOOL *stop) {
                [text addAttributes:look[1] range:hit.range];
            }];
        }
    }
    [text endEditing];
}

/// Takes the caret out of the box.
void lyla_pen_leave(void) {
    NSWindow *window = g_page.window;
    if (window.firstResponder == g_pen) [window makeFirstResponder:g_page];
}

@implementation LylaPen
- (void)drawRect:(NSRect)dirty {
    [super drawRect:dirty];
    if (self.string.length || self.hasMarkedText) return;
    NSMutableDictionary *look = [plain() mutableCopy];
    look[NSForegroundColorAttributeName] = ink(0x7d7a74);
    [self.hint drawAtPoint:self.textContainerOrigin withAttributes:look];
}
- (void)didChangeText {
    [super didChangeText];
    // Styling would break off a word that an input method is still putting together.
    if (!self.hasMarkedText) dress();
    self.needsDisplay = YES;
    g_changed = YES;
    lyla_wake();
}
- (void)doCommandBySelector:(SEL)command {
    if (command == @selector(insertNewline:) && !self.sheet) {
        if (NSApp.currentEvent.modifierFlags & NSEventModifierFlagShift) { [self insertNewlineIgnoringFieldEditor:nil]; return; }
        g_sent = YES;
        lyla_wake();
        return;
    }
    if (command == @selector(cancelOperation:)) { lyla_pen_leave(); lyla_wake(); return; }
    [super doCommandBySelector:command];
}
- (void)paste:(id)sender { [self pasteAsPlainText:sender]; }
@end

static NSView *page_view(void) {
    for (NSWindow *window in NSApp.windows)
        for (NSView *view in window.contentView.subviews)
            if ((window.styleMask & NSWindowStyleMaskResizable) && [view isKindOfClass:NSClassFromString(@"UiMetalView")]) return view;
    return nil;
}

/// Shows the text box at a place in the window, measured from its top left corner.
void lyla_pen_place(double x, double y, double w, double h, int32_t sheet) {
    if (!g_page) g_page = page_view();
    if (!g_page) return;
    if (!g_pen) {
        g_scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, w, h)];
        g_scroll.drawsBackground = NO;
        g_scroll.hasVerticalScroller = YES;
        g_scroll.autohidesScrollers = YES;
        g_scroll.scrollerStyle = NSScrollerStyleOverlay;
        g_scroll.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
        g_pen = [[LylaPen alloc] initWithFrame:NSMakeRect(0, 0, w, h)];
        g_pen.drawsBackground = NO;
        g_pen.richText = NO;
        g_pen.allowsUndo = YES;
        g_pen.verticallyResizable = YES;
        g_pen.maxSize = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
        g_pen.autoresizingMask = NSViewWidthSizable;
        g_pen.textContainerInset = NSZeroSize;
        g_pen.textContainer.lineFragmentPadding = 0;
        g_pen.textContainer.widthTracksTextView = YES;
        g_pen.insertionPointColor = ink(0xff6b2c);
        // Markdown is made of plain characters.
        g_pen.automaticQuoteSubstitutionEnabled = NO;
        g_pen.automaticDashSubstitutionEnabled = NO;
        g_pen.continuousSpellCheckingEnabled = YES;
        g_scroll.documentView = g_pen;
        [g_page.superview addSubview:g_scroll positioned:NSWindowAbove relativeTo:g_page];
    }
    if (g_pen.sheet != (sheet != 0)) { g_pen.sheet = sheet != 0; dress(); }
    NSRect frame = [g_page convertRect:NSMakeRect(x, y, w, h) toView:g_page.superview];
    if (!NSEqualRects(frame, g_scroll.frame)) {
        g_scroll.frame = frame;
        // As tall as its place, so a click under the last line counts too.
        g_pen.minSize = NSMakeSize(0, h);
        [g_pen sizeToFit];
    }
    g_scroll.hidden = NO;
}

void lyla_pen_hide(void) {
    if (!g_pen || g_scroll.hidden) return;
    lyla_pen_leave();
    g_scroll.hidden = YES;
}

/// Replaces the text and forgets what could be undone, because it belonged to another text.
void lyla_pen_write(const uint8_t *text, size_t length, const uint8_t *hint, size_t hint_length) {
    if (!g_pen) return;
    g_pen.hint = [[NSString alloc] initWithBytes:hint length:hint_length encoding:NSUTF8StringEncoding] ?: @"";
    [g_pen setAccessibilityLabel:g_pen.hint];
    NSString *new = [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] ?: @"";
    if (![new isEqualToString:g_pen.string]) {
        g_pen.string = new;
        [g_pen.undoManager removeAllActions];
        dress();
    }
    g_changed = NO;
    g_pen.needsDisplay = YES;
}

void lyla_pen_focus(void) {
    if (!g_pen || g_scroll.hidden) return;
    [g_pen.window makeFirstResponder:g_pen];
    g_pen.selectedRange = NSMakeRange(g_pen.string.length, 0);
    [g_pen scrollRangeToVisible:g_pen.selectedRange];
}

/// Puts Markdown around the picked words, or in front of the picked lines, or takes it away again.
void lyla_pen_mark(int32_t mark) {
    if (!g_pen || g_scroll.hidden || mark < 0 || mark > 4) return;
    [g_pen.window makeFirstResponder:g_pen];
    NSString *all = g_pen.string;
    NSRange at = g_pen.selectedRange;
    NSString *sign = @[@"**", @"*", @"## ", @"- ", @"> "][(NSUInteger)mark];
    NSString *new;
    NSRange then;
    if (mark < 2) {
        NSString *words = [all substringWithRange:at];
        BOOL on = words.length > 2 * sign.length && [words hasPrefix:sign] && [words hasSuffix:sign];
        new = on ? [words substringWithRange:NSMakeRange(sign.length, words.length - 2 * sign.length)] : [NSString stringWithFormat:@"%@%@%@", sign, words, sign];
        // Without picked words the caret goes between the marks.
        then = words.length ? NSMakeRange(at.location, new.length) : NSMakeRange(at.location + sign.length, 0);
    } else {
        at = [all lineRangeForRange:at];
        NSString *lines = [all substringWithRange:at];
        BOOL end = [lines hasSuffix:@"\n"];
        NSMutableArray *out = [NSMutableArray array];
        for (NSString *line in [(end ? [lines substringToIndex:lines.length - 1] : lines) componentsSeparatedByString:@"\n"])
            [out addObject:[line hasPrefix:sign] ? [line substringFromIndex:sign.length] : [sign stringByAppendingString:line]];
        new = [[out componentsJoinedByString:@"\n"] stringByAppendingString:end ? @"\n" : @""];
        then = NSMakeRange(at.location + new.length - (end ? 1 : 0), 0);
    }
    if (![g_pen shouldChangeTextInRange:at replacementString:new]) return;
    [g_pen.textStorage replaceCharactersInRange:at withString:new];
    [g_pen didChangeText];
    g_pen.selectedRange = then;
}

/// The length of the text when the owner changed it since the last look, or -1.
int64_t lyla_pen_changed(void) {
    if (!g_changed) return -1;
    g_changed = NO;
    return (int64_t)[g_pen.string lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
}

void lyla_pen_read(uint8_t *into, size_t length) {
    [g_pen.string getBytes:into maxLength:length usedLength:NULL encoding:NSUTF8StringEncoding options:0 range:NSMakeRange(0, g_pen.string.length) remainingRange:NULL];
}

/// Whether Enter was pressed on a message since the last look.
int32_t lyla_pen_sent(void) {
    BOOL sent = g_sent;
    g_sent = NO;
    return sent;
}

/// How tall the text is, all of it.
double lyla_pen_height(void) {
    if (!g_pen) return 0;
    [g_pen.layoutManager ensureLayoutForTextContainer:g_pen.textContainer];
    return [g_pen.layoutManager usedRectForTextContainer:g_pen.textContainer].size.height;
}
