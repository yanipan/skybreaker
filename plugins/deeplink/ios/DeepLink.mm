// Skybreaker deep links on iOS (1.1.1, 30/11/2026).
//
// Hands the URL that opened the app (custom scheme skybreaker://join?c=CODE or the
// universal link https://playskybreaker.shimonster.com/join/?c=CODE) to GDScript.
//
// Channel: the process environment variable SKYBREAKER_DEEPLINK. The DeepLink
// autoload (scripts/net/DeepLink.gd) reads it with OS.get_environment and clears it.
// No Godot headers, no Object subclass, no ClassDB: this file does not depend on the
// engine's C++ ABI, so the same binary works with the debug and the release template
// and survives engine updates. Godot's iOS main loop runs on the main thread, the
// same thread UIKit delivers these callbacks on.
//
// Where the URL comes from in Godot 4.6.3 (drivers/apple_embedded):
// - The app is a SwiftUI App with @UIApplicationDelegateAdaptor(GDTApplicationDelegate),
//   and GDTApplicationDelegate is also the scene delegate class (its
//   configurationForConnectingSceneSession). Under the scene life cycle UIKit sends
//   URLs to the SCENE delegate (scene:willConnectToSession:options: on a cold start,
//   scene:openURLContexts: / scene:continueUserActivity: while running), and
//   GDTApplicationDelegate implements none of these three, so they are added to that
//   class here at load time (or chained in front of an existing implementation).
// - The app delegate path (application:openURL:options:, continueUserActivity, launch
//   options) is covered too, through GDTApplicationDelegate's public addService:.
//
// QR scanner (1.1.1, lane D): Godot 4.6.3 has no iOS camera backend, so the join
// screen's camera button opens a NATIVE full-screen scanner (AVCaptureSession +
// AVCaptureMetadataOutput, QR only, back camera) over the game. GDScript asks for it
// with OS.shell_open("skybreaker://scan"). Godot's shell_open = canOpenURL + openURL
// on UIApplication; both are swizzled below so our own command URLs never leave the
// process (no LSApplicationQueriesSchemes needed, no round trip through the system,
// synchronous for camstatus). Commands (skybreaker://<host>):
//   scan[?lang=he]  ask for the camera if needed, then show the scanner; when the
//                   camera is off: alert with Open Settings / Cancel
//   camstatus       refresh SKYBREAKER_CAMSTATUS now (read right after shell_open)
//   settings        open this app's page in the Settings app
// Environment variables (read by scripts/net/CoopLobbyUI.gd CamIO; set on the main thread):
//   SKYBREAKER_SCANNER    "1": this plugin is in the build
//   SKYBREAKER_CAMSTATUS  granted | undetermined | denied | restricted | none (no camera);
//                         never prompts; refreshed at launch, on every return to the
//                         foreground, after the permission prompt and on camstatus
//   SKYBREAKER_SCAN_EVENT closed | type | found | denied (read once and cleared by GDScript)
// A scanned invite (new URL, old yanipan.github.io URL, skybreaker://join?c=) goes
// through the deep link channel above (SKYBREAKER_DEEPLINK), so the game joins it the
// same way as a link opened from outside. Any other QR: "not a Skybreaker code", the
// scanner keeps looking. Simulator slice only: skybreaker://scan?fake=<url>[&fake=...]
// plays those strings as scans ("close" / "type" press those buttons), 2 s then every
// 2.5 s (no camera there); device builds do not contain it.
// VisionKit's DataScannerViewController is Swift-only (and iOS 16+), so AVFoundation.
//
// Build: plugins/deeplink/ios/build.sh -> ios/plugins/deeplink/DeepLink.xcframework

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdlib.h>

static const char *kSbEnv = "SKYBREAKER_DEEPLINK";

static BOOL sb_is_command(NSURL *url);
static void sb_run_command(NSURL *url);

static void sb_deliver_url(NSURL *url) {
	if (url == nil) {
		return;
	}
	if (sb_is_command(url)) {   // skybreaker://scan opened from outside (simctl openurl, a link)
		sb_run_command(url);
		return;
	}
	NSString *s = url.absoluteString;
	if (s.length == 0 || s.length > 1024) {
		return;
	}
	NSLog(@"[DeepLink] %@", s);
	setenv(kSbEnv, s.UTF8String, 1);
}

static void sb_deliver_activity(NSUserActivity *activity) {
	if (activity != nil && [activity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
		sb_deliver_url(activity.webpageURL);
	}
}

// --- QR scanner (lane D) ---

static const char *kSbScannerEnv = "SKYBREAKER_SCANNER";
static const char *kSbCamEnv = "SKYBREAKER_CAMSTATUS";
static const char *kSbEventEnv = "SKYBREAKER_SCAN_EVENT";
static NSString *const kSbHost = @"playskybreaker.shimonster.com";
static NSString *const kSbOldHost = @"yanipan.github.io";

static NSString *sb_lang = @"en";

// Window text: English, Hebrew, Spanish (game language passed as ?lang=, else the
// phone's first language), English for every other language.
static NSString *sb_t(NSString *key) {
	static NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *table = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		table = @{
			@"en" : @{
				@"hint" : @"Point the camera at your friend's QR code.",
				@"notours" : @"Not a Skybreaker code. Keep looking.",
				@"type" : @"TYPE THE CODE",
				@"close" : @"Close",
				@"nocam" : @"No camera found. Type the code instead.",
				@"off_title" : @"Camera access is off",
				@"off_msg" : @"Allow the camera for Skybreaker in Settings to scan your friend's QR code.",
				@"settings" : @"Open Settings",
				@"cancel" : @"Cancel",
			},
			@"he" : @{
				@"hint" : @"כוונו את המצלמה לקוד ה-QR של החבר.",
				@"notours" : @"זה לא קוד של Skybreaker. ממשיכים לחפש.",
				@"type" : @"הקלדת הקוד",
				@"close" : @"סגירה",
				@"nocam" : @"לא נמצאה מצלמה. הקלידו את הקוד.",
				@"off_title" : @"הגישה למצלמה כבויה",
				@"off_msg" : @"אפשרו ל-Skybreaker גישה למצלמה בהגדרות כדי לסרוק את קוד ה-QR של החבר.",
				@"settings" : @"פתיחת ההגדרות",
				@"cancel" : @"ביטול",
			},
			@"es" : @{
				@"hint" : @"Apunta la cámara al código QR de tu amigo.",
				@"notours" : @"No es un código de Skybreaker. Sigue buscando.",
				@"type" : @"ESCRIBIR EL CÓDIGO",
				@"close" : @"Cerrar",
				@"nocam" : @"No hay cámara. Escribe el código.",
				@"off_title" : @"El acceso a la cámara está desactivado",
				@"off_msg" : @"Permite la cámara para Skybreaker en Ajustes para escanear el código QR de tu amigo.",
				@"settings" : @"Abrir Ajustes",
				@"cancel" : @"Cancelar",
			},
		};
	});
	NSString *v = table[sb_lang][key];
	return v != nil ? v : table[@"en"][key];
}

static void sb_set_lang(NSString *code) {
	NSString *c = code.lowercaseString;
	if (c.length == 0) {
		c = NSLocale.preferredLanguages.firstObject.lowercaseString ?: @"en";
	}
	if ([c hasPrefix:@"he"] || [c hasPrefix:@"iw"]) {
		sb_lang = @"he";
	} else if ([c hasPrefix:@"es"]) {
		sb_lang = @"es";
	} else {
		sb_lang = @"en";
	}
}

static void sb_event(NSString *e) {
	NSLog(@"[DeepLink] scan event %@", e);
	setenv(kSbEventEnv, e.UTF8String, 1);
}

static BOOL sb_has_camera(void) {
	return [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo] != nil;
}

// Never prompts.
static NSString *sb_cam_status(void) {
	switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo]) {
		case AVAuthorizationStatusDenied:
			return @"denied";
		case AVAuthorizationStatusRestricted:
			return @"restricted";
		case AVAuthorizationStatusAuthorized:
			return sb_has_camera() ? @"granted" : @"none";
		default:
			return sb_has_camera() ? @"undetermined" : @"none";
	}
}

static void sb_publish_status(void) {
	setenv(kSbCamEnv, sb_cam_status().UTF8String, 1);
}

static NSString *sb_query(NSURLComponents *c, NSString *name) {
	for (NSURLQueryItem *q in c.queryItems) {
		if ([q.name.lowercaseString isEqualToString:name]) {
			return q.value;
		}
	}
	return nil;
}

// Same rules as DeepLink.parse_code (scripts/net/DeepLink.gd): the three invite forms
// with a 6-character letters/digits code.
static BOOL sb_is_invite(NSString *text) {
	NSString *t = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
	if (t.length == 0 || t.length > 1024) {
		return NO;
	}
	NSURLComponents *c = [NSURLComponents componentsWithString:t];
	if (c == nil) {
		return NO;
	}
	NSString *scheme = c.scheme.lowercaseString ?: @"";
	NSString *host = c.host.lowercaseString ?: @"";
	NSString *path = c.path.lowercaseString ?: @"";
	BOOL ok = NO;
	if ([scheme isEqualToString:@"skybreaker"]) {
		ok = [host isEqualToString:@"join"] && (path.length == 0 || [path isEqualToString:@"/"]);
	} else if ([scheme isEqualToString:@"https"] || [scheme isEqualToString:@"http"]) {
		if ([host isEqualToString:kSbHost] || [host isEqualToString:[@"www." stringByAppendingString:kSbHost]]) {
			ok = [path isEqualToString:@"/join"] || [path isEqualToString:@"/join/"];
		} else if ([host isEqualToString:kSbOldHost]) {
			ok = [path isEqualToString:@"/skybreaker/join"] || [path isEqualToString:@"/skybreaker/join/"];
		}
	}
	if (!ok) {
		return NO;
	}
	NSString *code = [[[sb_query(c, @"c") ?: @"" uppercaseString] stringByReplacingOccurrencesOfString:@" " withString:@""]
			stringByReplacingOccurrencesOfString:@"-"
									  withString:@""];
	if (code.length != 6) {
		return NO;
	}
	NSCharacterSet *bad = [[NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"] invertedSet];
	return [code rangeOfCharacterFromSet:bad].location == NSNotFound;
}

@interface SBScanViewController : UIViewController <AVCaptureMetadataOutputObjectsDelegate>
@property(nonatomic, strong) AVCaptureSession *session;
@property(nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@property(nonatomic, strong) dispatch_queue_t sessionQueue;
@property(nonatomic, strong) UIView *frameBox;
@property(nonatomic, strong) UILabel *hint;
@property(nonatomic, copy) NSString *lastBad;
@property(nonatomic, assign) NSTimeInterval lastBadAt;
@property(nonatomic, assign) NSInteger hintGen;
@property(nonatomic, assign) BOOL done;
@property(nonatomic, assign) BOOL noCamera;
- (void)takeScan:(NSString *)text;
- (void)onClose;
- (void)onType;
@end

static SBScanViewController *sb_scanner = nil;

@implementation SBScanViewController

- (BOOL)prefersStatusBarHidden {
	return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	return UIInterfaceOrientationMaskPortrait;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = UIColor.blackColor;
	self.view.accessibilityIdentifier = @"SkybreakerScanner";
	self.sessionQueue = dispatch_queue_create("skybreaker.scan", DISPATCH_QUEUE_SERIAL);
	[self buildSession];
	[self buildOverlay];
}

- (void)buildSession {
	AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera
																 mediaType:AVMediaTypeVideo
																  position:AVCaptureDevicePositionBack];
	if (device == nil) {
		device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
	}
	NSError *err = nil;
	AVCaptureDeviceInput *input = device != nil ? [AVCaptureDeviceInput deviceInputWithDevice:device error:&err] : nil;
	AVCaptureSession *session = [AVCaptureSession new];
	session.automaticallyConfiguresApplicationAudioSession = NO;   // leave the game's audio alone
	AVCaptureMetadataOutput *output = [AVCaptureMetadataOutput new];
	if (input == nil || ![session canAddInput:input]) {
		NSLog(@"[DeepLink] scanner: no camera (%@)", err);
		self.noCamera = YES;
		return;
	}
	[session addInput:input];
	if (![session canAddOutput:output]) {
		self.noCamera = YES;
		return;
	}
	[session addOutput:output];
	[output setMetadataObjectsDelegate:self queue:dispatch_get_main_queue()];
	if ([output.availableMetadataObjectTypes containsObject:AVMetadataObjectTypeQRCode]) {
		output.metadataObjectTypes = @[ AVMetadataObjectTypeQRCode ];
	}
	self.session = session;
	self.preview = [AVCaptureVideoPreviewLayer layerWithSession:session];
	self.preview.videoGravity = AVLayerVideoGravityResizeAspectFill;
	[self.view.layer insertSublayer:self.preview atIndex:0];
}

- (void)buildOverlay {
	UIColor *cyan = [UIColor colorWithRed:0.35 green:0.9 blue:1.0 alpha:1.0];
	UIView *box = [UIView new];
	box.layer.borderColor = cyan.CGColor;
	box.layer.borderWidth = 3;
	box.layer.cornerRadius = 18;
	box.userInteractionEnabled = NO;
	box.hidden = self.noCamera;
	[self.view addSubview:box];
	self.frameBox = box;

	UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
	close.translatesAutoresizingMaskIntoConstraints = NO;
	UIImage *x = [UIImage systemImageNamed:@"xmark.circle.fill"
						 withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:34 weight:UIImageSymbolWeightBold]];
	[close setImage:x forState:UIControlStateNormal];
	close.tintColor = UIColor.whiteColor;
	close.accessibilityLabel = sb_t(@"close");
	close.accessibilityIdentifier = @"ScanClose";
	[close addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:close];

	UILabel *hint = [UILabel new];
	hint.translatesAutoresizingMaskIntoConstraints = NO;
	hint.numberOfLines = 0;
	hint.textAlignment = NSTextAlignmentCenter;
	hint.textColor = UIColor.whiteColor;
	hint.font = [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];
	hint.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
	hint.layer.cornerRadius = 12;
	hint.layer.masksToBounds = YES;
	hint.text = self.noCamera ? sb_t(@"nocam") : sb_t(@"hint");
	[self.view addSubview:hint];
	self.hint = hint;

	UIButton *type = [UIButton buttonWithType:UIButtonTypeSystem];
	type.translatesAutoresizingMaskIntoConstraints = NO;
	[type setTitle:sb_t(@"type") forState:UIControlStateNormal];
	type.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
	[type setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
	type.layer.borderColor = UIColor.whiteColor.CGColor;
	type.layer.borderWidth = 2;
	type.layer.cornerRadius = 12;
	type.accessibilityIdentifier = @"ScanTypeCode";
	[type addTarget:self action:@selector(onType) forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:type];

	UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
	[NSLayoutConstraint activateConstraints:@[
		[close.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
		[close.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],
		[close.widthAnchor constraintEqualToConstant:56],
		[close.heightAnchor constraintEqualToConstant:56],
		[type.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-24],
		[type.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
		[type.heightAnchor constraintEqualToConstant:52],
		[type.widthAnchor constraintGreaterThanOrEqualToConstant:220],
		[hint.bottomAnchor constraintEqualToAnchor:type.topAnchor constant:-20],
		[hint.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
		[hint.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
		[hint.heightAnchor constraintGreaterThanOrEqualToConstant:52],
	]];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	self.preview.frame = self.view.bounds;
	CGSize s = self.view.bounds.size;
	CGFloat side = MIN(s.width, s.height) * 0.7;
	self.frameBox.frame = CGRectMake((s.width - side) * 0.5, (s.height - side) * 0.42, side, side);
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	AVCaptureSession *session = self.session;
	if (session != nil) {
		dispatch_async(self.sessionQueue, ^{
			[session startRunning];   // blocking: never on the main thread
		});
	}
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self stopSession];
}

- (void)stopSession {
	AVCaptureSession *session = self.session;
	if (session != nil) {
		dispatch_async(self.sessionQueue, ^{
			[session stopRunning];
		});
	}
}

- (void)finish:(NSString *)event url:(NSString *)url {
	if (self.done) {
		return;
	}
	self.done = YES;
	[self stopSession];
	sb_event(event);
	[self.presentingViewController dismissViewControllerAnimated:YES
													  completion:^{
														  sb_scanner = nil;
														  if (url != nil) {
															  sb_deliver_url([NSURL URLWithString:url]);
														  }
													  }];
}

- (void)onClose {
	[self finish:@"closed" url:nil];
}

- (void)onType {
	[self finish:@"type" url:nil];
}

- (void)showHint:(NSString *)text forSecs:(double)secs {
	self.hint.text = text;
	NSInteger gen = ++self.hintGen;
	__weak SBScanViewController *weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(secs * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		SBScanViewController *me = weakSelf;
		if (me != nil && me.hintGen == gen && !me.done) {
			me.hint.text = sb_t(@"hint");
		}
	});
}

- (void)takeScan:(NSString *)text {
	if (self.done || text.length == 0) {
		return;
	}
	NSString *t = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
	if (sb_is_invite(t)) {
		NSLog(@"[DeepLink] scanned invite %@", t);
		UINotificationFeedbackGenerator *haptic = [UINotificationFeedbackGenerator new];
		[haptic notificationOccurred:UINotificationFeedbackTypeSuccess];
		[self finish:@"found" url:t];
		return;
	}
	NSTimeInterval now = NSDate.timeIntervalSinceReferenceDate;
	if ([t isEqualToString:self.lastBad] && now - self.lastBadAt < 2.0) {
		return;   // the same foreign code, still in view
	}
	NSLog(@"[DeepLink] scanned, not ours: %@", [t substringToIndex:MIN((NSUInteger)80, t.length)]);
	self.lastBad = t;
	self.lastBadAt = now;
	[self showHint:sb_t(@"notours") forSecs:2.0];
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray<__kindof AVMetadataObject *> *)objects fromConnection:(AVCaptureConnection *)connection {
	for (AVMetadataObject *obj in objects) {
		if ([obj isKindOfClass:[AVMetadataMachineReadableCodeObject class]] && [obj.type isEqualToString:AVMetadataObjectTypeQRCode]) {
			[self takeScan:((AVMetadataMachineReadableCodeObject *)obj).stringValue];
			if (self.done) {
				return;
			}
		}
	}
}

@end

static UIViewController *sb_top_view_controller(void) {
	UIWindow *window = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:[UIWindowScene class]]) {
			continue;
		}
		for (UIWindow *w in ((UIWindowScene *)scene).windows) {
			if (w.isKeyWindow) {
				window = w;
			} else if (window == nil) {
				window = w;
			}
		}
	}
	UIViewController *vc = window.rootViewController;
	while (vc.presentedViewController != nil && !vc.presentedViewController.isBeingDismissed) {
		vc = vc.presentedViewController;
	}
	return vc;
}

static void sb_open_settings(void) {
	NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
	[UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}

static void sb_alert_camera_off(void) {
	UIViewController *top = sb_top_view_controller();
	if (top == nil || [top isKindOfClass:[UIAlertController class]]) {
		return;
	}
	UIAlertController *a = [UIAlertController alertControllerWithTitle:sb_t(@"off_title")
															   message:sb_t(@"off_msg")
														preferredStyle:UIAlertControllerStyleAlert];
	[a addAction:[UIAlertAction actionWithTitle:sb_t(@"cancel") style:UIAlertActionStyleCancel handler:nil]];
	[a addAction:[UIAlertAction actionWithTitle:sb_t(@"settings")
										  style:UIAlertActionStyleDefault
										handler:^(UIAlertAction *action) {
											sb_open_settings();
										}]];
	[top presentViewController:a animated:YES completion:nil];
}

static SBScanViewController *sb_present_scanner(void) {
	if (sb_scanner != nil) {
		return sb_scanner;
	}
	UIViewController *top = sb_top_view_controller();
	if (top == nil) {
		NSLog(@"[DeepLink] scanner: no view controller to present on");
		return nil;
	}
	SBScanViewController *vc = [SBScanViewController new];
	vc.modalPresentationStyle = UIModalPresentationFullScreen;
	sb_scanner = vc;
	NSLog(@"[DeepLink] scanner presented");
	[top presentViewController:vc animated:YES completion:nil];
	return vc;
}

static void sb_scan_command(NSURLComponents *c) {
	sb_set_lang(sb_query(c, @"lang"));
#if TARGET_OS_SIMULATOR
	NSMutableArray<NSString *> *fakes = [NSMutableArray array];
	for (NSURLQueryItem *q in c.queryItems) {
		if ([q.name isEqualToString:@"fake"] && q.value.length > 0) {
			[fakes addObject:q.value];
		}
	}
	if (fakes.count > 0) {   // no camera in the Simulator: play the strings as scans
		SBScanViewController *vc = sb_present_scanner();
		for (NSUInteger i = 0; i < fakes.count; i++) {
			NSString *f = fakes[i];
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((2.0 + 2.5 * i) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
				if ([f isEqualToString:@"close"]) {   // the X button
					[vc onClose];
				} else if ([f isEqualToString:@"type"]) {   // TYPE THE CODE
					[vc onType];
				} else {
					[vc takeScan:f];
				}
			});
		}
		return;
	}
#endif
	switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo]) {
		case AVAuthorizationStatusAuthorized:
			sb_present_scanner();
			break;
		case AVAuthorizationStatusNotDetermined:
			[AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo
									 completionHandler:^(BOOL granted) {
										 dispatch_async(dispatch_get_main_queue(), ^{
											 sb_publish_status();
											 if (granted) {
												 sb_present_scanner();
											 } else {
												 sb_event(@"denied");
											 }
										 });
									 }];
			break;
		default:
			sb_alert_camera_off();
			break;
	}
}

static BOOL sb_is_command(NSURL *url) {
	if (url == nil || ![url.scheme.lowercaseString isEqualToString:@"skybreaker"]) {
		return NO;
	}
	NSString *h = url.host.lowercaseString;
	return [h isEqualToString:@"scan"] || [h isEqualToString:@"camstatus"] || [h isEqualToString:@"settings"];
}

static void sb_run_command(NSURL *url) {
	NSString *h = url.host.lowercaseString;
	sb_publish_status();   // synchronous: GDScript reads it right after shell_open returns
	if ([h isEqualToString:@"camstatus"]) {
		return;
	}
	NSLog(@"[DeepLink] command %@ (camera %s)", h, getenv(kSbCamEnv));
	NSURLComponents *c = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
	// Out of the engine's frame (shell_open is called from inside GDScript).
	dispatch_async(dispatch_get_main_queue(), ^{
		if ([h isEqualToString:@"settings"]) {
			sb_open_settings();
		} else {
			sb_scan_command(c);
		}
	});
}

// OS.shell_open on iOS (os_apple_embedded.mm): canOpenURL, then
// openURL:options:completionHandler:. Our command URLs stop here.
typedef BOOL (*SbCanOpenImp)(id, SEL, NSURL *);
typedef void (*SbOpenImp)(id, SEL, NSURL *, NSDictionary *, void (^)(BOOL));

static void sb_swizzle_open_url(void) {
	Class app = [UIApplication class];
	Method can = class_getInstanceMethod(app, @selector(canOpenURL:));
	Method open = class_getInstanceMethod(app, @selector(openURL:options:completionHandler:));
	if (can == NULL || open == NULL) {
		NSLog(@"[DeepLink] UIApplication open methods not found; in-game scan trigger is off");
		return;
	}
	SbCanOpenImp orig_can = (SbCanOpenImp)method_getImplementation(can);
	SbOpenImp orig_open = (SbOpenImp)method_getImplementation(open);
	method_setImplementation(can, imp_implementationWithBlock(^BOOL(id self_, NSURL *url) {
		if (sb_is_command(url)) {
			static BOOL logged = NO;
			if (!logged) {   // what the system alone would answer (evidence for the lane report)
				logged = YES;
				NSLog(@"[DeepLink] canOpenURL(own scheme) without this hook would return %d", (int)orig_can(self_, @selector(canOpenURL:), url));
			}
			return YES;
		}
		return orig_can(self_, @selector(canOpenURL:), url);
	}));
	method_setImplementation(open, imp_implementationWithBlock(^(id self_, NSURL *url, NSDictionary *options, void (^done)(BOOL)) {
		if (sb_is_command(url)) {
			sb_run_command(url);
			if (done != nil) {
				done(YES);
			}
			return;
		}
		orig_open(self_, @selector(openURL:options:completionHandler:), url, options, done);
	}));
}

static void sb_scanner_install(void) {
	sb_swizzle_open_url();
	dispatch_async(dispatch_get_main_queue(), ^{   // first run loop turn, after main(): no AVFoundation before main
		sb_publish_status();
	});
	[NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification
													object:nil
													 queue:NSOperationQueue.mainQueue
												usingBlock:^(NSNotification *note) {
													sb_publish_status();   // back from Settings or the prompt
												}];
}

// --- App delegate service (registered with GDTApplicationDelegate addService:) ---

@interface SBDeepLinkService : NSObject <UIApplicationDelegate>
@end

@implementation SBDeepLinkService

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	sb_deliver_url(launchOptions[UIApplicationLaunchOptionsURLKey]);
	NSDictionary *ua = launchOptions[UIApplicationLaunchOptionsUserActivityDictionaryKey];
	if ([ua isKindOfClass:[NSDictionary class]]) {
		for (id value in ua.allValues) {
			if ([value isKindOfClass:[NSUserActivity class]]) {
				sb_deliver_activity((NSUserActivity *)value);
			}
		}
	}
	return NO;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
	sb_deliver_url(url);
	return YES;
}

- (BOOL)application:(UIApplication *)application continueUserActivity:(NSUserActivity *)userActivity restorationHandler:(void (^)(NSArray<id<UIUserActivityRestoring>> *))restorationHandler {
	sb_deliver_activity(userActivity);
	return YES;
}

@end

// --- Scene delegate methods, added to GDTApplicationDelegate ---

static void sb_scene_will_connect(UIScene *scene, UISceneConnectionOptions *options) API_AVAILABLE(ios(13.0)) {
	for (UIOpenURLContext *ctx in options.URLContexts) {
		sb_deliver_url(ctx.URL);
	}
	for (NSUserActivity *activity in options.userActivities) {
		sb_deliver_activity(activity);
	}
}

static void sb_scene_open_urls(NSSet<UIOpenURLContext *> *contexts) API_AVAILABLE(ios(13.0)) {
	for (UIOpenURLContext *ctx in contexts) {
		sb_deliver_url(ctx.URL);
	}
}

// Adds `block` as the implementation of `sel` on `cls`; if the class already has
// one, the block runs first and then calls the original.
typedef void (*SbImp3)(id, SEL, id, id, id);
typedef void (*SbImp2)(id, SEL, id, id);

static void sb_add_or_chain_2(Class cls, SEL sel, const char *types, void (^body)(id, id)) {
	Method m = class_getInstanceMethod(cls, sel);
	if (m == NULL) {
		IMP imp = imp_implementationWithBlock(^(id self_, id a, id b) {
			body(a, b);
		});
		class_addMethod(cls, sel, imp, types);
		return;
	}
	SbImp2 orig = (SbImp2)method_getImplementation(m);
	IMP imp = imp_implementationWithBlock(^(id self_, id a, id b) {
		body(a, b);
		orig(self_, sel, a, b);
	});
	method_setImplementation(m, imp);
}

static void sb_add_or_chain_3(Class cls, SEL sel, const char *types, void (^body)(id, id, id)) {
	Method m = class_getInstanceMethod(cls, sel);
	if (m == NULL) {
		IMP imp = imp_implementationWithBlock(^(id self_, id a, id b, id c) {
			body(a, b, c);
		});
		class_addMethod(cls, sel, imp, types);
		return;
	}
	SbImp3 orig = (SbImp3)method_getImplementation(m);
	IMP imp = imp_implementationWithBlock(^(id self_, id a, id b, id c) {
		body(a, b, c);
		orig(self_, sel, a, b, c);
	});
	method_setImplementation(m, imp);
}

static void sb_install_scene_hooks(Class cls) {
	if (@available(iOS 13.0, *)) {
		sb_add_or_chain_3(cls, @selector(scene:willConnectToSession:options:), "v@:@@@", ^(id scene, id session, id options) {
			sb_scene_will_connect((UIScene *)scene, (UISceneConnectionOptions *)options);
		});
		sb_add_or_chain_2(cls, @selector(scene:openURLContexts:), "v@:@@", ^(id scene, id contexts) {
			sb_scene_open_urls((NSSet<UIOpenURLContext *> *)contexts);
		});
		sb_add_or_chain_2(cls, @selector(scene:continueUserActivity:), "v@:@@", ^(id scene, id activity) {
			sb_deliver_activity((NSUserActivity *)activity);
		});
	}
}

// Runs after every +load in the app binary (so GDTApplicationDelegate's +load has
// created its services array) and before main(): earlier than any launch or scene
// callback, which covers the cold start.
__attribute__((constructor)) static void sb_deeplink_install(void) {
	@autoreleasepool {
		setenv(kSbScannerEnv, "1", 1);
		sb_scanner_install();
		Class cls = NSClassFromString(@"GDTApplicationDelegate");
		if (cls == Nil) {
			NSLog(@"[DeepLink] GDTApplicationDelegate not found; deep links are off");
			return;
		}
		sb_install_scene_hooks(cls);
		SEL add = NSSelectorFromString(@"addService:");
		if ([cls respondsToSelector:add]) {
			static SBDeepLinkService *service = nil;
			service = [SBDeepLinkService new];
			((void (*)(id, SEL, id))objc_msgSend)(cls, add, service);
		}
	}
}

// Referenced from the export's generated plugin code (DeepLink.gdip), which also
// makes the linker keep this object file. Nothing else to do at engine start.
void deeplink_plugin_init() {
}

void deeplink_plugin_deinit() {
}
