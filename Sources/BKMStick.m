#import "BKMStick.h"
#import "BKMTouchInjector.h"

static NSMutableSet *gAtivos;
static CGFloat gCX = 0.13, gCY = 0.79;
static BOOL gPressionado = NO;
static BKMDir gUltima = BKMDirNone;

@implementation BKMStick

+ (void)iniciar {
    if (!gAtivos) gAtivos = [NSMutableSet set];
}

+ (void)recalcular {
    [self iniciar];
    CGFloat dx = 0, dy = 0;
    for (NSNumber *n in gAtivos) {
        switch ((BKMDir)n.integerValue) {
            case BKMDirUp:    dy -= 1; break;
            case BKMDirDown:  dy += 1; break;
            case BKMDirLeft:  dx -= 1; break;
            case BKMDirRight: dx += 1; break;
            default: break;
        }
    }
    CGFloat raio = 0.055;
    CGFloat nx = gCX, ny = gCY;

    if (dx == 0 && dy == 0) {
        if (gPressionado) {
            [BKMTouchInjector injetar:BKMPhaseUp dedo:18 nx:gCX ny:gCY];
            gPressionado = NO;
        }
        return;
    }
    CGFloat m = sqrt(dx * dx + dy * dy);
    nx = gCX + (dx / m) * raio;
    ny = gCY + (dy / m) * raio;

    if (!gPressionado) {
        [BKMTouchInjector injetar:BKMPhaseDown dedo:18 nx:nx ny:ny];
        gPressionado = YES;
    } else {
        [BKMTouchInjector injetar:BKMPhaseMove dedo:18 nx:nx ny:ny];
    }
}

+ (void)apertar:(BKMDir)dir centroX:(CGFloat)nx centroY:(CGFloat)ny {
    gCX = nx; gCY = ny; gUltima = dir;
    [self iniciar];
    [gAtivos addObject:@(dir)];
    [self recalcular];
}

+ (void)soltar:(BKMDir)dir {
    [self iniciar];
    [gAtivos removeObject:@(dir)];
    [self recalcular];
}

+ (void)liberarTudo {
    [gAtivos removeAllObjects];
    [self recalcular];
}
@end
