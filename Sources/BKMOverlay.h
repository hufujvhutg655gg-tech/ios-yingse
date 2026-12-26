#import <UIKit/UIKit.h>
#import "BKMConfig.h"

@interface BKMOverlay : NSObject
+ (instancetype)shared;
- (void)instalar;
@property (nonatomic, assign) BOOL capturandoTecla;
@property (nonatomic, assign) BOOL capturandoMouse;
- (void)receberUsage:(uint16_t)usage;
- (void)receberMouseMask:(uint8_t)mask;
- (void)recarregar;
@end
