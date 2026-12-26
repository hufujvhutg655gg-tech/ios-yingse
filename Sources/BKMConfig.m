#import "BKMConfig.h"

static NSString *BKMCaminho(void) {
    NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    return [doc stringByAppendingPathComponent:@"BallKeyMapper.plist"];
}

@implementation BKMItem
- (instancetype)init {
    if ((self = [super init])) {
        _macroCount = 3;
        _macroInterval = 90;
        _label = @"";
    }
    return self;
}
@end

@implementation BKMConfig

+ (instancetype)shared {
    static BKMConfig *s; static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [BKMConfig new]; [s carregar]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _items = [NSMutableArray array];
        _mouseLook = YES;
        _sensibilidade = 1.0;
        _ligado = YES;
    }
    return self;
}

- (void)carregar {
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:BKMCaminho()];
    if (!d) { [self restaurarPadrao]; return; }

    _mouseLook = [d[@"mouseLook"] boolValue];
    _sensibilidade = [d[@"sensibilidade"] doubleValue] ?: 1.0;
    _ligado = [d[@"ligado"] boolValue];

    [_items removeAllObjects];
    NSInteger i = 1;
    for (NSDictionary *r in d[@"items"]) {
        BKMItem *it = [BKMItem new];
        it.usage = (uint16_t)[r[@"usage"] unsignedIntValue];
        it.mouseMask = (uint8_t)[r[@"mouseMask"] unsignedIntValue];
        it.action = (BKMAction)[r[@"action"] integerValue];
        it.stickDir = (BKMDir)[r[@"stickDir"] integerValue];
        it.nx = [r[@"nx"] doubleValue];
        it.ny = [r[@"ny"] doubleValue];
        it.macroCount = [r[@"macroCount"] integerValue] ?: 3;
        it.macroInterval = [r[@"macroInterval"] integerValue] ?: 90;
        it.label = r[@"label"] ?: @"";
        it.dedo = i++;
        [_items addObject:it];
    }
    if (_items.count == 0) [self restaurarPadrao];
}

- (void)salvar {
    NSMutableArray *arr = [NSMutableArray array];
    for (BKMItem *it in _items) {
        [arr addObject:@{
            @"usage": @(it.usage), @"mouseMask": @(it.mouseMask),
            @"action": @(it.action), @"stickDir": @(it.stickDir),
            @"nx": @(it.nx), @"ny": @(it.ny),
            @"macroCount": @(it.macroCount), @"macroInterval": @(it.macroInterval),
            @"label": it.label ?: @""
        }];
    }
    NSDictionary *d = @{ @"items": arr, @"mouseLook": @(_mouseLook),
                         @"sensibilidade": @(_sensibilidade), @"ligado": @(_ligado) };
    [d writeToFile:BKMCaminho() atomically:YES];
}

- (BKMItem *)adicionarItem {
    BKMItem *it = [BKMItem new];
    it.label = @"novo";
    it.action = BKMActionTap;
    it.nx = 0.5; it.ny = 0.5;
    it.dedo = _items.count + 1;
    [_items addObject:it];
    [self salvar];
    return it;
}

- (void)removerItem:(BKMItem *)item {
    if (!item) return;
    [_items removeObject:item];
    NSInteger i = 1;
    for (BKMItem *it in _items) it.dedo = i++;
    [self salvar];
}

- (BKMItem *)itemParaUsage:(uint16_t)usage {
    if (!usage) return nil;
    for (BKMItem *it in _items) if (it.usage == usage) return it;
    return nil;
}

- (BKMItem *)itemParaMouseMask:(uint8_t)mask {
    if (!mask) return nil;
    for (BKMItem *it in _items) if (it.mouseMask && (it.mouseMask & mask)) return it;
    return nil;
}

- (NSString *)nomeDoTipo:(BKMAction)a {
    switch (a) {
        case BKMActionTap:   return @"clique";
        case BKMActionHold:  return @"segurar";
        case BKMActionMacro: return @"macro";
        case BKMActionStick: return @"direcional";
    }
    return @"?";
}

- (void)restaurarPadrao {
    [_items removeAllObjects];
    _mouseLook = YES; _sensibilidade = 1.0; _ligado = YES;

    struct { uint16_t u; BKMDir d; CGFloat x; CGFloat y; NSString *l; } stick[] = {
        { 26, BKMDirUp,    0.13, 0.70, @"W cima" },
        { 22, BKMDirDown,  0.13, 0.88, @"S baixo" },
        {  4, BKMDirLeft,  0.06, 0.79, @"A esq" },
        {  7, BKMDirRight, 0.20, 0.79, @"D dir" },
    };
    for (int i = 0; i < 4; i++) {
        BKMItem *it = [BKMItem new];
        it.usage = stick[i].u; it.action = BKMActionStick;
        it.stickDir = stick[i].d; it.nx = stick[i].x; it.ny = stick[i].y;
        it.label = stick[i].l; it.dedo = i + 1;
        [_items addObject:it];
    }

    struct { uint16_t u; uint8_t m; BKMAction a; CGFloat x; CGFloat y; NSString *l; } resto[] = {
        { 44, 0, BKMActionTap,  0.82, 0.80, @"espaco pular" },
        {  0, 1, BKMActionTap,  0.90, 0.62, @"clique esq atirar" },
        {  0, 2, BKMActionHold, 0.86, 0.42, @"clique dir mirar" },
        { 21, 0, BKMActionTap,  0.72, 0.86, @"R recarregar" },
        {  6, 0, BKMActionHold, 0.75, 0.72, @"C agachar" },
        { 30, 0, BKMActionTap,  0.62, 0.90, @"1 arma 1" },
        { 31, 0, BKMActionTap,  0.68, 0.90, @"2 arma 2" },
        { 32, 0, BKMActionTap,  0.74, 0.90, @"3 arma 3" },
    };
    NSInteger i = 5;
    for (int k = 0; k < 8; k++) {
        BKMItem *it = [BKMItem new];
        it.usage = resto[k].u; it.mouseMask = resto[k].m; it.action = resto[k].a;
        it.nx = resto[k].x; it.ny = resto[k].y; it.label = resto[k].l;
        it.dedo = i++;
        [_items addObject:it];
    }
    [self salvar];
}
@end
