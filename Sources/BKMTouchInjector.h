#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, BKMPhase) { BKMPhaseDown = 0, BKMPhaseMove = 1, BKMPhaseUp = 2 };

extern BOOL gUseSystemDispatch;

@interface BKMTouchInjector : NSObject
+ (void)injetar:(BKMPhase)phase dedo:(NSInteger)dedo nx:(CGFloat)nx ny:(CGFloat)ny;
@end
