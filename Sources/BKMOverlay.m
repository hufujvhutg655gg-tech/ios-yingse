#import "BKMOverlay.h"
#import "BKMTouchInjector.h"

@interface BKMJanela : UIWindow
@end
@implementation BKMJanela
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
    UIView *v = [super hitTest:p withEvent:e];
    return (v == self.rootViewController.view) ? nil : v;
}
@end

@interface BKMOverlay ()
@property (nonatomic, strong) BKMJanela *janela;
@property (nonatomic, strong) UIButton *bola;
@property (nonatomic, strong) UIView *painel;
@property (nonatomic, strong) UIScrollView *lista;
@property (nonatomic, strong) BKMItem *alvoCoord;
@end

@implementation BKMOverlay

+ (instancetype)shared {
    static BKMOverlay *s; static dispatch_once_t o;
    dispatch_once(&o, ^{ s = [BKMOverlay new]; });
    return s;
}

- (void)instalar {
    if (self.janela) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindowScene *cena = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) { cena = (UIWindowScene *)s; break; }
        }
        if (!cena) return;

        self.janela = [[BKMJanela alloc] initWithWindowScene:cena];
        self.janela.frame = cena.coordinateSpace.bounds;
        self.janela.windowLevel = UIWindowLevelAlert + 5;
        self.janela.backgroundColor = [UIColor clearColor];

        UIViewController *vc = [UIViewController new];
        vc.view.backgroundColor = [UIColor clearColor];
        self.janela.rootViewController = vc;
        self.janela.hidden = NO;

        self.bola = [UIButton buttonWithType:UIButtonTypeCustom];
        self.bola.frame = CGRectMake(8, 80, 44, 44);
        self.bola.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
        self.bola.layer.cornerRadius = 22;
        self.bola.titleLabel.font = [UIFont boldSystemFontOfSize:12];
        [self.bola setTitle:@"BKM" forState:UIControlStateNormal];
        [self.bola addTarget:self action:@selector(alternarPainel) forControlEvents:UIControlEventTouchUpInside];
        [vc.view addSubview:self.bola];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(arrastar:)];
        [self.bola addGestureRecognizer:pan];
    });
}

- (void)arrastar:(UIPanGestureRecognizer *)g {
    CGPoint p = [g translationInView:self.bola.superview];
    CGPoint c = self.bola.center;
    self.bola.center = CGPointMake(c.x + p.x, c.y + p.y);
    [g setTranslation:CGPointZero inView:self.bola.superview];
}

- (void)alternarPainel {
    if (self.painel) {
        [self.painel removeFromSuperview];
        self.painel = nil;
        return;
    }
    [self construirPainel];
}

- (UILabel *)rotulo:(NSString *)t fonte:(CGFloat)f negrito:(BOOL)b {
    UILabel *l = [UILabel new];
    l.text = t;
    l.textColor = [UIColor whiteColor];
    l.font = b ? [UIFont boldSystemFontOfSize:f] : [UIFont systemFontOfSize:f];
    return l;
}

- (UIButton *)botao:(NSString *)t acao:(SEL)a {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:t forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:11];
    b.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    b.layer.cornerRadius = 5;
    [b addTarget:self action:a forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)construirPainel {
    CGFloat L = 8, T = 130, W = 320, H = 380;
    UIView *p = [[UIView alloc] initWithFrame:CGRectMake(L, T, W, H)];
    p.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.93];
    p.layer.cornerRadius = 12;
    p.clipsToBounds = YES;
    [self.janela.rootViewController.view addSubview:p];
    self.painel = p;

    UILabel *tit = [self rotulo:@"BallKeyMapper  pt-BR" fonte:13 negrito:YES];
    tit.frame = CGRectMake(10, 8, 220, 18);
    [p addSubview:tit];

    UIButton *fechar = [self botao:@"fechar" acao:@selector(alternarPainel)];
    fechar.frame = CGRectMake(W - 66, 6, 56, 22);
    [p addSubview:fechar];

    UIButton *add = [self botao:@"+ nova tecla" acao:@selector(adicionar)];
    add.frame = CGRectMake(10, 32, 96, 24);
    [p addSubview:add];

    UIButton *rest = [self botao:@"restaurar padrao" acao:@selector(restaurar)];
    rest.frame = CGRectMake(112, 32, 116, 24);
    [p addSubview:rest];

    UIButton *salvar = [self botao:@"salvar" acao:@selector(salvar)];
    salvar.frame = CGRectMake(234, 32, 76, 24);
    [p addSubview:salvar];

    self.lista = [[UIScrollView alloc] initWithFrame:CGRectMake(6, 62, W - 12, H - 118)];
    [p addSubview:self.lista];

    BKMConfig *cfg = [BKMConfig shared];

    UISwitch *ml = [[UISwitch alloc] initWithFrame:CGRectMake(W - 56, H - 50, 51, 31)];
    ml.on = cfg.mouseLook;
    ml.transform = CGAffineTransformMakeScale(0.75, 0.75);
    [ml addTarget:self action:@selector(trocarMouseLook:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:ml];
    UILabel *lm = [self rotulo:@"olhar com o mouse" fonte:11 negrito:NO];
    lm.frame = CGRectMake(10, H - 42, 140, 16);
    [p addSubview:lm];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(150, H - 46, W - 214, 24)];
    sl.minimumValue = 0.2; sl.maximumValue = 3.0; sl.value = cfg.sensibilidade;
    [sl addTarget:self action:@selector(trocarSens:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:sl];

    [self recarregar];
}

- (void)recarregar {
    for (UIView *v in self.lista.subviews) [v removeFromSuperview];

    BKMConfig *cfg = [BKMConfig shared];
    CGFloat y = 0;

    for (BKMItem *it in cfg.items) {
        UIView *linha = [[UIView alloc] initWithFrame:CGRectMake(0, y, self.lista.bounds.size.width, 46)];
        linha.backgroundColor = [UIColor colorWithWhite:1 alpha:0.06];
        linha.layer.cornerRadius = 6;

        NSString *nome = it.label.length ? it.label : @"(vazio)";
        UILabel *l = [self rotulo:nome fonte:11 negrito:NO];
        l.frame = CGRectMake(8, 4, 150, 16);
        [linha addSubview:l];

        UILabel *info = [self rotulo:
            [NSString stringWithFormat:@"%@  %d,%d  dedo %ld",
                [cfg nomeDoTipo:it.action],
                (int)(it.nx * 100), (int)(it.ny * 100), (long)it.dedo]
            fonte:9 negrito:NO];
        info.textColor = [UIColor colorWithWhite:0.7 alpha:1];
        info.frame = CGRectMake(8, 22, 150, 14);
        [linha addSubview:info];

        UIButton *capt = [self botao:@"capturar" acao:@selector(capturar:)];
        capt.tag = [cfg.items indexOfObject:it];
        capt.frame = CGRectMake(160, 8, 62, 26);
        [linha addSubview:capt];

        UIButton *coord = [self botao:@"pegar XY" acao:@selector(pegarCoord:)];
        coord.tag = capt.tag;
        coord.frame = CGRectMake(226, 8, 56, 26);
        [linha addSubview:coord];

        UIButton *tipo = [self botao:@"tipo" acao:@selector(trocarTipo:)];
        tipo.tag = capt.tag;
        tipo.frame = CGRectMake(286, 8, 34, 26);
        [linha addSubview:tipo];

        UIButton *del = [self botao:@"x" acao:@selector(apagar:)];
        del.tag = capt.tag;
        del.frame = CGRectMake(324, 8, 24, 26);
        [linha addSubview:del];

        [self.lista addSubview:linha];
        y += 50;
    }
    self.lista.contentSize = CGSizeMake(self.lista.bounds.size.width, y);
}

- (void)adicionar {
    [[BKMConfig shared] adicionarItem];
    [self recarregar];
}

- (void)restaurar {
    [[BKMConfig shared] restaurarPadrao];
    [self recarregar];
}

- (void)salvar {
    [[BKMConfig shared] salvar];
}

- (void)apagar:(UIButton *)b {
    BKMConfig *cfg = [BKMConfig shared];
    if (b.tag < (NSInteger)cfg.items.count) {
        [cfg removerItem:cfg.items[b.tag]];
        [self recarregar];
    }
}

- (void)trocarTipo:(UIButton *)b {
    BKMConfig *cfg = [BKMConfig shared];
    if (b.tag >= (NSInteger)cfg.items.count) return;
    BKMItem *it = cfg.items[b.tag];
    it.action = (BKMAction)((it.action + 1) % 4);
    if (it.action == BKMActionStick && it.stickDir == BKMDirNone) it.stickDir = BKMDirUp;
    [cfg salvar];
    [self recarregar];
}

- (void)capturar:(UIButton *)b {
    BKMConfig *cfg = [BKMConfig shared];
    if (b.tag >= (NSInteger)cfg.items.count) return;
    self.alvoCoord = cfg.items[b.tag];
    self.capturandoTecla = YES;
    self.capturandoMouse = YES;
    [b setTitle:@"aguardando" forState:UIControlStateNormal];
}

- (void)receberUsage:(uint16_t)usage {
    if (!self.capturandoTecla || !self.alvoCoord) return;
    self.alvoCoord.usage = usage;
    self.alvoCoord.mouseMask = 0;
    self.alvoCoord.label = [NSString stringWithFormat:@"tecla %u", usage];
    self.capturandoTecla = NO;
    self.capturandoMouse = NO;
    self.alvoCoord = nil;
    [[BKMConfig shared] salvar];
    [self recarregar];
}

- (void)receberMouseMask:(uint8_t)mask {
    if (!self.capturandoMouse || !self.alvoCoord) return;
    self.alvoCoord.mouseMask = mask;
    self.alvoCoord.usage = 0;
    self.alvoCoord.label = (mask & 1) ? @"clique esquerdo" : @"clique direito";
    self.capturandoTecla = NO;
    self.capturandoMouse = NO;
    self.alvoCoord = nil;
    [[BKMConfig shared] salvar];
    [self recarregar];
}

- (void)pegarCoord:(UIButton *)b {
    BKMConfig *cfg = [BKMConfig shared];
    if (b.tag >= (NSInteger)cfg.items.count) return;
    BKMItem *alvo = cfg.items[b.tag];

    UIView *capa = [[UIView alloc] initWithFrame:self.janela.bounds];
    capa.backgroundColor = [UIColor colorWithWhite:0 alpha:0.15];
    capa.tag = 9999;
    [self.janela.rootViewController.view addSubview:capa];

    UITapGestureRecognizer *t = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(capturarToque:)];
    [capa addGestureRecognizer:t];
    self.alvoCoord = alvo;
}

- (void)capturarToque:(UITapGestureRecognizer *)g {
    UIView *capa = [self.janela.rootViewController.view viewWithTag:9999];
    CGPoint p = [g locationInView:capa];
    CGSize tam = capa.bounds.size;
    if (self.alvoCoord && tam.width > 0 && tam.height > 0) {
        self.alvoCoord.nx = p.x / tam.width;
        self.alvoCoord.ny = p.y / tam.height;
        [[BKMConfig shared] salvar];
    }
    [capa removeFromSuperview];
    self.alvoCoord = nil;
    [self recarregar];
}

- (void)trocarMouseLook:(UISwitch *)s {
    [BKMConfig shared].mouseLook = s.on;
    [[BKMConfig shared] salvar];
}

- (void)trocarSens:(UISlider *)s {
    [BKMConfig shared].sensibilidade = s.value;
    [[BKMConfig shared] salvar];
}
@end
