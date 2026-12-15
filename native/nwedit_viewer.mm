// nwedit_viewer: a minimal, chromeless native window hosting WKWebView
// (macOS's own built-in web engine), pointed at a local HTML file given as
// argv[1]. Not a bundled browser -- no Chromium/WebKit shipped, just a thin
// shell around what the OS already provides. This is nwplot's `interactive`
// option's preferred launch path (see nwplot.ado); it falls back to
// `view browse` if this binary isn't present for the current platform
// (see NweditViewerAvailable() in unw_core.do), so this file compiling or
// not never breaks the underlying feature, only whether the view is
// chromeless or an ordinary browser tab.
//
// No third-party dependency (deliberately not vendoring webview/webview --
// that project restructured to a multi-file CMake build partway through
// this feature's own development, and a task this narrow doesn't need an
// abstraction layer over Cocoa/WebKit, which are already present via Xcode
// on every macOS build/runtime target this package supports).

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

// Bridges the JS-side Save/Export buttons to a native NSSavePanel. An
// ordinary browser tab (the `view browse` fallback) gets a working
// download for free via the usual blob + `<a download>` click, but a bare
// WKWebView like this one - no Safari/Chrome chrome, no download delegate
// configured - silently no-ops a download-attribute anchor click: confirmed
// directly, Save/Export did nothing when clicked in this window even
// though the identical buttons worked under `view browse`. This handler is
// nwplot's side of that gap: nwedit_template.html's own hasNativeSave
// feature-detect posts {filename, dataBase64} here instead of trying the
// anchor trick whenever it detects it's running inside this native viewer.
// Unattended export: when the viewer is started with a second argument
// (`nwmovie ..., export(file)`), the page exports by itself and posts the
// result here; the handler then writes it to that path without a dialog
// and quits. A failed export posts {error} instead, written to
// <path>.error so that the waiting Stata command can report it.
static NSString *gAutoOut = nil;
static BOOL gAutoDone = NO;   // set once the unattended export has written its file (or its .error)

@interface NweditSaveBridge : NSObject <WKScriptMessageHandler>
- (void)handleSaveRequest:(NSDictionary *)body;
@end

// Without this, closing the one-and-only window leaves the process itself
// still running -- a regular-activation-policy app (below) gets a Dock
// icon, and Cocoa does not quit an app just because its last window closed
// unless a delegate says to. Each `nwplot ... interactive` call stages and
// launches a FRESH randomly-named copy of this binary (see nwplot.ado's own
// `_nwedit_viewercopy` local), so without this the user accumulates one
// orphaned, windowless Dock icon per interactive call -- reported directly
// as "a weird winexec window ... stays even when I close the nwplot
// viewer", sitting in the Dock (literally the bottom of the screen).
@interface NweditAppDelegate : NSObject <NSApplicationDelegate>
@end

@implementation NweditAppDelegate
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
	return YES;
}
// Unattended export: if the window is closed (or the app quit) before the page has posted its
// result, say so in <path>.error, so that the waiting Stata command stops at once with a clear
// message instead of waiting for its timeout (3.20.1).
- (void)applicationWillTerminate:(NSNotification *)notification {
	if (gAutoOut && !gAutoDone) {
		[@"the viewer window was closed before the export had finished; leave the window open until it closes by itself"
			writeToFile:[gAutoOut stringByAppendingString:@".error"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
	}
}
@end

@implementation NweditSaveBridge

- (void)userContentController:(WKUserContentController *)userContentController
       didReceiveScriptMessage:(WKScriptMessage *)message {
	[self handleSaveRequest:message.body];
}

// Split out from the WKScriptMessageHandler callback above so this logic is
// directly callable with a plain NSDictionary, independent of constructing
// a real WKScriptMessage (whose .body has no public initializer) -- makes
// this testable standalone.
- (void)handleSaveRequest:(NSDictionary *)body {
	if (![body isKindOfClass:[NSDictionary class]]) return;
	// nwdraw: only the drawing goes back to Stata; a picture (JPEG, EPS) gets the Save panel below
	NSString *fn0 = body[@"filename"];
	BOOL picture = gAutoOut && [gAutoOut hasSuffix:@".nwdraw"] && ![body[@"error"] isKindOfClass:[NSString class]]
		&& [fn0 isKindOfClass:[NSString class]] && ![fn0 hasSuffix:@".nwdraw"];
	if (gAutoOut && !picture) {
		NSString *err = body[@"error"];
		if ([err isKindOfClass:[NSString class]]) {
			[err writeToFile:[gAutoOut stringByAppendingString:@".error"] atomically:YES
				encoding:NSUTF8StringEncoding error:nil];
		} else {
			NSString *b64a = body[@"dataBase64"];
			NSData *d = [b64a isKindOfClass:[NSString class]]
				? [[NSData alloc] initWithBase64EncodedString:b64a options:NSDataBase64DecodingIgnoreUnknownCharacters]
				: nil;
			if (!d) [@"no data received from the page" writeToFile:[gAutoOut stringByAppendingString:@".error"]
				atomically:YES encoding:NSUTF8StringEncoding error:nil];
			else if (![d writeToFile:gAutoOut atomically:YES])
				[[@"could not write " stringByAppendingString:gAutoOut] writeToFile:[gAutoOut stringByAppendingString:@".error"]
					atomically:YES encoding:NSUTF8StringEncoding error:nil];
		}
		gAutoDone = YES;
		[NSApp terminate:nil];
		return;
	}
	NSString *filename = body[@"filename"];
	NSString *b64 = body[@"dataBase64"];
	if (![filename isKindOfClass:[NSString class]] || ![b64 isKindOfClass:[NSString class]]) return;

	NSData *data = [[NSData alloc] initWithBase64EncodedString:b64
		options:NSDataBase64DecodingIgnoreUnknownCharacters];
	if (!data) return;

	NSSavePanel *panel = [NSSavePanel savePanel];
	[panel setNameFieldStringValue:filename];
	// Plain modal, not a sheet: this handler already runs synchronously off
	// a JS call, and runModal blocking until the user picks a location or
	// cancels is exactly the "there should be a dialog box" behavior asked
	// for, with no extra completion-handler plumbing needed for a one-shot
	// save like this.
	if ([panel runModal] == NSModalResponseOK) {
		NSError *error = nil;
		[data writeToURL:panel.URL options:NSDataWritingAtomic error:&error];
		if (error) {
			NSAlert *alert = [[NSAlert alloc] init];
			alert.messageText = @"Could not save file";
			alert.informativeText = error.localizedDescription;
			[alert runModal];
		}
	}
}

@end

int main(int argc, const char *argv[]) {
	if (argc < 2) {
		fprintf(stderr, "usage: nwedit_viewer <path-to-html-file> [<output-file>]\n");
		return 1;
	}

	@autoreleasepool {
		NSString *path = [NSString stringWithUTF8String:argv[1]];
		NSURL *fileURL = [NSURL fileURLWithPath:path];
		if (argc >= 3) gAutoOut = [NSString stringWithUTF8String:argv[2]];

		[NSApplication sharedApplication];
		[NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
		NweditAppDelegate *appDelegate = [[NweditAppDelegate alloc] init];
		[NSApp setDelegate:appDelegate];

		NSRect frame = NSMakeRect(0, 0, 1280, 860);
		NSUInteger styleMask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
			NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable;
		NSWindow *window = [[NSWindow alloc] initWithContentRect:frame
			styleMask:styleMask
			backing:NSBackingStoreBuffered
			defer:NO];
		[window setTitle:@"nwplot interactive"];
		// 1280 x 860 does not fit every screen (a laptop with large scaling): stay within the
		// usable area, without menu bar and Dock
		NSScreen *screen = [NSScreen mainScreen];
		if (screen) {
			NSRect usable = [screen visibleFrame];
			NSRect outer = [window frame];
			if (outer.size.width > usable.size.width || outer.size.height > usable.size.height) {
				outer.size.width = MIN(outer.size.width, usable.size.width);
				outer.size.height = MIN(outer.size.height, usable.size.height);
				[window setFrame:outer display:NO];
				frame = [window contentRectForFrameRect:outer];
				frame.origin = NSZeroPoint;
			}
		}
		[window center];

		WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
		// Registered before loadFileURL: below, so window.webkit.messageHandlers.nwedit
		// already exists by the time the page's own <script> runs its
		// hasNativeSave feature-detect at load.
		NweditSaveBridge *saveBridge = [[NweditSaveBridge alloc] init];
		[config.userContentController addScriptMessageHandler:saveBridge name:@"nwedit"];

		WKWebView *webView = [[WKWebView alloc] initWithFrame:frame configuration:config];
		[webView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];
		// allowingReadAccessToURL: the file's own directory -- the page is
		// fully self-contained (data + vendored JS inlined by nwplot.ado),
		// so no broader filesystem access is needed.
		[webView loadFileURL:fileURL allowingReadAccessToURL:[fileURL URLByDeletingLastPathComponent]];

		[window setContentView:webView];
		[window makeKeyAndOrderFront:nil];
		id exportActivity = nil;
		// nwdraw uses the same channel, but the user works in the window: no floating, its own title
		BOOL drawing = [gAutoOut hasSuffix:@".nwdraw"];
		if (drawing) [window setTitle:@"nwdraw"];
		if (gAutoOut && !drawing) {
			// Unattended export: keep the window on top and the process out of
			// App Nap, since a covered window gets no animation frames and its
			// timers are throttled, which can stall the export.
			[window setLevel:NSFloatingWindowLevel];
			[window setTitle:@"nwmovie: exporting"];
			exportActivity = [[NSProcessInfo processInfo]
				beginActivityWithOptions:(NSActivityUserInitiated | NSActivityLatencyCritical)
				reason:@"nwmovie export"];
		}

		[NSApp activateIgnoringOtherApps:YES];
		[NSApp run];
	}
	return 0;
}
