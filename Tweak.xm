#import <UIKit/UIKit.h>
#import "Sources/BKMConfig.h"
#import "Sources/BKMInput.h"
#import "Sources/BKMOverlay.h"

static NSMutableSet *gTeclasPresas;

@interface UIPress (BKM)
@property (nonatomic, readonly) UIKey *key;
@property (nonatomic, readonly) unsigned int buttonMask;
@end

static void BKMSincronizar(UIEvent *ev) {
    if (!gTeclasPresas) gTeclasPresas = [NSMutableSet set];

    NSMutableSet *agora = [NSMutableSet set];
    for (UIPress *p in ev.allPresses) {
        if (![p respondsToSelector:@selector(key)]) continue;
        UIKey *k = p.key;
        if (!k) continue;
        [agora addObject:@(k.keyCode)];
    }

    for (NSNumber *n in agora) {
        if (![gTeclasPresas containsObject:n]) {
            [gTeclasPresas addObject:n];
            [BKMInput tecla:(uint16_t)n.unsignedIntValue down:YES];
        }
    }
    NSMutableSet *saíram = [gTeclasPresas mutableCopy];
    [saíram minusSet:agora];
    for (NSNumber *n in saíram) {
        [gTeclasPresas removeObject:n];
        [BKMInput tecla:(uint16_t)n.unsignedIntValue down:NO];
    }
}

%hook UIApplication

- (void)sendEvent:(UIEvent *)event {
    if ([BKMConfig shared].ligado && event.type == UIEventTypePresses) {
        BKMSincronizar(event);
    }
    %orig;
}

%end

static void BKMInstalar(void) {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                      object:nil queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *n) {
        [[BKMOverlay shared] instalar];
        [BKMInput iniciarHID];
    }];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidEnterBackgroundNotification
                                                      object:nil queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *n) {
        [BKMInput liberarTudo];
    }];
}

%ctor {
    @autoreleasepool {
        if (!MSHookFunction) return;
        BKMInstalar();
    }
}
