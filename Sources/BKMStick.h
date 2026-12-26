#import <Foundation/Foundation.h>
#import "BKMConfig.h"

@interface BKMStick : NSObject
+ (void)apertar:(BKMDir)dir centroX:(CGFloat)nx centroY:(CGFloat)ny;
+ (void)soltar:(BKMDir)dir;
+ (void)liberarTudo;
@end
