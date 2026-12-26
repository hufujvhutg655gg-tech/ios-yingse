#import "BKMTouchInjector.h"
#import <IOKit/hid/IOHIDEvent.h>
#import <mach/mach_time.h>

BOOL gUseSystemDispatch = NO;

typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;
extern void IOHIDEventSystemClientDispatchEvent(IOHIDEventSystemClientRef client, IOHIDEventRef event);

static IOHIDEventSystemClientRef gClient = NULL;

@interface UIApplication (BKMPreencher)
- (void)_enqueueHIDEvent:(IOHIDEventRef)event;
@end

@implementation BKMTouchInjector

+ (UIWindow *)janela {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) return w;
        }
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.windowLevel == UIWindowLevelNormal) return w;
        }
    }
    return [UIApplication sharedApplication].keyWindow;
}

+ (void)injetar:(BKMPhase)phase dedo:(NSInteger)dedo nx:(CGFloat)nx ny:(CGFloat)ny {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self injetar:phase dedo:dedo nx:nx ny:ny]; });
        return;
    }
    UIWindow *win = [self janela];
    if (!win) return;

    CGSize tam = win.bounds.size;
    CGFloat x = MAX(0, MIN(tam.width,  nx * tam.width));
    CGFloat y = MAX(0, MIN(tam.height, ny * tam.height));

    BOOL down = (phase == BKMPhaseDown);

    IOHIDEventRef ev = IOHIDEventCreateDigitizerEvent(
        kCFAllocatorDefault, mach_absolute_time(), kIOHIDDigitizerTransducerTypeHand,
        0, (uint32_t)dedo, kIOHIDEventOptionNone, down ? 1 : 0,
        0, 0, 0, 0, 0, 0, 0, 0);
    if (!ev) return;

    IOHIDEventSetIntegerValue(ev, kIOHIDEventFieldDigitizerIsDisplayIntegrated, 1);
    IOHIDEventSetIntegerValue(ev, kIOHIDEventFieldDigitizerIndex, (int64_t)dedo);
    IOHIDEventSetIntegerValue(ev, kIOHIDEventFieldDigitizerIdentity, (int64_t)dedo);
    IOHIDEventSetFloatValue(ev, kIOHIDEventFieldDigitizerX, (double)x);
    IOHIDEventSetFloatValue(ev, kIOHIDEventFieldDigitizerY, (double)y);
    IOHIDEventSetFloatValue(ev, kIOHIDEventFieldDigitizerMajorRadius, 5.0);
    IOHIDEventSetFloatValue(ev, kIOHIDEventFieldDigitizerMinorRadius, 5.0);
    IOHIDEventSetFloatValue(ev, kIOHIDEventFieldDigitizerPressure, 1.0);
    IOHIDEventSetIntegerValue(ev, kIOHIDEventFieldDigitizerRange, 1);

    if (gUseSystemDispatch) {
        if (!gClient) {
            extern IOHIDEventSystemClientRef IOHIDEventSystemClientCreate(CFAllocatorRef);
            gClient = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
        }
        if (gClient) IOHIDEventSystemClientDispatchEvent(gClient, ev);
        else [[UIApplication sharedApplication] _enqueueHIDEvent:ev];
    } else {
        [[UIApplication sharedApplication] _enqueueHIDEvent:ev];
    }

    CFRelease(ev);
}
@end
