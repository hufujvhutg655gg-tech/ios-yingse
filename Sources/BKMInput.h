#import <Foundation/Foundation.h>

@interface BKMInput : NSObject
+ (void)iniciarHID;
+ (void)tecla:(uint16_t)usage down:(BOOL)down;
+ (void)botaoMouse:(uint8_t)mask down:(BOOL)down;
+ (void)mouseMoveDX:(CGFloat)dx dy:(CGFloat)dy;
+ (void)liberarTudo;
@end
