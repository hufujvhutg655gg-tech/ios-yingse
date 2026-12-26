#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, BKMAction) {
    BKMActionTap   = 0,
    BKMActionHold  = 1,
    BKMActionMacro = 2,
    BKMActionStick = 3,
};

typedef NS_ENUM(NSInteger, BKMDir) {
    BKMDirNone  = 0,
    BKMDirUp    = 1,
    BKMDirDown  = 2,
    BKMDirLeft  = 3,
    BKMDirRight = 4,
};

@interface BKMItem : NSObject
@property (nonatomic, assign) uint16_t usage;     // HID usage de teclado, 0 = nenhum
@property (nonatomic, assign) uint8_t  mouseMask; // 1 = esquerdo, 2 = direito, 0 = nenhum
@property (nonatomic, assign) BKMAction action;
@property (nonatomic, assign) BKMDir stickDir;
@property (nonatomic, assign) CGFloat nx;
@property (nonatomic, assign) CGFloat ny;
@property (nonatomic, assign) NSInteger macroCount;
@property (nonatomic, assign) NSInteger macroInterval; // ms
@property (nonatomic, copy)   NSString *label;
@property (nonatomic, assign) BOOL ativo;              // estado de hold
@property (nonatomic, assign) NSInteger dedo;          // índice de dedo fixo
@end

@interface BKMConfig : NSObject
@property (nonatomic, strong) NSMutableArray<BKMItem *> *items;
@property (nonatomic, assign) BOOL mouseLook;
@property (nonatomic, assign) CGFloat sensibilidade;
@property (nonatomic, assign) BOOL ligado;

+ (instancetype)shared;
- (void)carregar;
- (void)salvar;
- (void)restaurarPadrao;
- (BKMItem *)itemParaUsage:(uint16_t)usage;
- (BKMItem *)itemParaMouseMask:(uint8_t)mask;
- (BKMItem *)adicionarItem;
- (void)removerItem:(BKMItem *)item;
- (NSString *)nomeDoTipo:(BKMAction)a;
@end
