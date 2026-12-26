#import "BKMInput.h"
#import "BKMConfig.h"
#import "BKMTouchInjector.h"
#import "BKMStick.h"
#import "BKMOverlay.h"
#import <IOKit/hid/IOHIDEventSystemClient.h>
#import <IOKit/hid/IOHIDEvent.h>
#import <IOKit/hid/IOHIDKeys.h>

typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;

extern IOHIDEventSystemClientRef IOHIDEventSystemClientCreate(CFAllocatorRef);
extern void IOHIDEventSystemClientSetMatching(IOHIDEventSystemClientRef, CFDictionaryRef);
extern void IOHIDEventSystemClientScheduleWithRunLoop(IOHIDEventSystemClientRef, CFRunLoopRef, CFStringRef);
extern void IOHIDEventSystemClientRegisterEventCallback(IOHIDEventSystemClientRef,
        void (*)(void *, void *, IOHIDEventSystemClientRef, IOHIDEventRef), void *, void *);

static uint32_t gMascaraAnterior = 0;
static BOOL gOlhando = NO;
static CGFloat gOffX = 0, gOffY = 0;

@implementation BKMInput

+ (void)iniciarHID {
    IOHIDEventSystemClientRef cli = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
    if (!cli) return;

    NSDictionary *match = @{
        @kIOHIDDeviceUsagePageKey: @(kHIDPage_GenericDesktop),
        @kIOHIDDeviceUsageKey: @(kHIDUsage_GD_Mouse)
    };
    IOHIDEventSystemClientSetMatching(cli, (__bridge CFDictionaryRef)match);
    IOHIDEventSystemClientRegisterEventCallback(cli, callback, NULL, NULL);
    IOHIDEventSystemClientScheduleWithRunLoop(cli, CFRunLoopGetMain(), kCFRunLoopDefaultMode);

    IOHIDEventSystemClientRef cli2 = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
    if (cli2) {
        NSDictionary *m2 = @{
            @kIOHIDDeviceUsagePageKey: @(kHIDPage_GenericDesktop),
            @kIOHIDDeviceUsageKey: @(kHIDUsage_GD_Keyboard)
        };
        IOHIDEventSystemClientSetMatching(cli2, (__bridge CFDictionaryRef)m2);
        IOHIDEventSystemClientRegisterEventCallback(cli2, callback, NULL, NULL);
        IOHIDEventSystemClientScheduleWithRunLoop(cli2, CFRunLoopGetMain(), kCFRunLoopDefaultMode);
    }
}

static void callback(void *target, void *refcon, IOHIDEventSystemClientRef client, IOHIDEventRef ev) {
    IOHIDEventType tipo = IOHIDEventGetType(ev);

    if (tipo == kIOHIDEventTypeKeyboard) {
        uint32_t uso = (uint32_t)IOHIDEventGetIntegerValue(ev, kIOHIDEventFieldKeyboardUsage);
        BOOL down = IOHIDEventGetIntegerValue(ev, kIOHIDEventFieldKeyboardDown) != 0;
        if (uso) [BKMInput tecla:(uint16_t)uso down:down];
        return;
    }

    if (tipo == kIOHIDEventTypeMouse || tipo == kIOHIDEventTypePointer) {
        double dx = IOHIDEventGetFloatValue(ev, kIOHIDEventFieldMouseX);
        double dy = IOHIDEventGetFloatValue(ev, kIOHIDEventFieldMouseY);
        if (dx != 0 || dy != 0) [BKMInput mouseMoveDX:dx dy:dy];

        uint32_t mask = (uint32_t)IOHIDEventGetIntegerValue(ev, kIOHIDEventFieldMouseButtonMask);
        if (mask != gMascaraAnterior) {
            uint32_t mudou = mask ^ gMascaraAnterior;
            for (int i = 0; i < 3; i++) {
                uint32_t bit = (1u << i);
                if (mudou & bit) {
                    BOOL down = (mask & bit) != 0;
                    [BKMInput botaoMouse:(uint8_t)bit down:down];
                }
            }
            gMascaraAnterior = mask;
        }
    }
}

+ (void)executar:(BKMItem *)it down:(BOOL)down {
    if (!it) return;
    BKMConfig *cfg = [BKMConfig shared];

    switch (it.action) {
        case BKMActionStick:
            if (down) [BKMStick apertar:it.stickDir centroX:it.nx centroY:it.ny];
            else      [BKMStick soltar:it.stickDir];
            break;

        case BKMActionTap:
            if (down) {
                [BKMTouchInjector injetar:BKMPhaseDown dedo:it.dedo nx:it.nx ny:it.ny];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.045 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{
                    [BKMTouchInjector injetar:BKMPhaseUp dedo:it.dedo nx:it.nx ny:it.ny];
                });
            }
            break;

        case BKMActionHold:
            [BKMTouchInjector injetar:down ? BKMPhaseDown : BKMPhaseUp dedo:it.dedo nx:it.nx ny:it.ny];
            break;

        case BKMActionMacro:
            if (down) {
                NSInteger n = MAX(1, it.macroCount);
                NSInteger passo = MAX(40, it.macroInterval);
                for (NSInteger k = 0; k < n; k++) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((k * passo) * NSEC_PER_MSEC)),
                                   dispatch_get_main_queue(), ^{
                        [BKMTouchInjector injetar:BKMPhaseDown dedo:it.dedo nx:it.nx ny:it.ny];
                        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.04 * NSEC_PER_SEC)),
                                       dispatch_get_main_queue(), ^{
                            [BKMTouchInjector injetar:BKMPhaseUp dedo:it.dedo nx:it.nx ny:it.ny];
                        });
                    });
                }
            }
            break;
    }
    (void)cfg;
}

+ (void)tecla:(uint16_t)usage down:(BOOL)down {
    BKMOverlay *ov = [BKMOverlay shared];
    if (down && ov.capturandoTecla) { [ov receberUsage:usage]; return; }
    [self executar:[[BKMConfig shared] itemParaUsage:usage] down:down];
}

+ (void)botaoMouse:(uint8_t)mask down:(BOOL)down {
    BKMOverlay *ov = [BKMOverlay shared];
    if (down && ov.capturandoMouse) { [ov receberMouseMask:mask]; return; }
    [self executar:[[BKMConfig shared] itemParaMouseMask:mask] down:down];
}

+ (void)mouseMoveDX:(CGFloat)dx dy:(CGFloat)dy {
    BKMConfig *cfg = [BKMConfig shared];
    if (!cfg.ligado || !cfg.mouseLook) return;

    CGFloat s = cfg.sensibilidade * 0.0022;

    if (!gOlhando) {
        gOlhando = YES; gOffX = 0; gOffY = 0;
        [BKMTouchInjector injetar:BKMPhaseDown dedo:19 nx:0.5 ny:0.5];
    }

    gOffX += dx * s;
    gOffY += dy * s;

    if (fabs(gOffX) > 0.11 || fabs(gOffY) > 0.11) {
        CGFloat ax = MAX(0.02, MIN(0.98, 0.5 + gOffX));
        CGFloat ay = MAX(0.02, MIN(0.98, 0.5 + gOffY));
        [BKMTouchInjector injetar:BKMPhaseUp dedo:19 nx:ax ny:ay];
        gOffX = 0; gOffY = 0;
        [BKMTouchInjector injetar:BKMPhaseDown dedo:19 nx:0.5 ny:0.5];
    } else {
        CGFloat ax = MAX(0.02, MIN(0.98, 0.5 + gOffX));
        CGFloat ay = MAX(0.02, MIN(0.98, 0.5 + gOffY));
        [BKMTouchInjector injetar:BKMPhaseMove dedo:19 nx:ax ny:ay];
    }
}

+ (void)liberarTudo {
    [BKMStick liberarTudo];
    if (gOlhando) {
        [BKMTouchInjector injetar:BKMPhaseUp dedo:19 nx:0.5 ny:0.5];
        gOlhando = NO; gOffX = 0; gOffY = 0;
    }
    for (BKMItem *it in [BKMConfig shared].items) {
        if (it.action == BKMActionHold) {
            [BKMTouchInjector injetar:BKMPhaseUp dedo:it.dedo nx:it.nx ny:it.ny];
        }
    }
}
@end
