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
// Build: plugins/deeplink/ios/build.sh -> ios/plugins/deeplink/DeepLink.xcframework

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdlib.h>

static const char *kSbEnv = "SKYBREAKER_DEEPLINK";

static void sb_deliver_url(NSURL *url) {
	if (url == nil) {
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
