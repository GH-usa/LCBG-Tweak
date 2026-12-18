#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

@interface LCBGConfiguration : NSObject
@property (nonatomic, strong) NSString *backgroundType;
@property (nonatomic, assign) BOOL blurEnabled;
+ (instancetype)sharedConfig;
- (UIImage *)backgroundImageForCurrentDevice;
@end

@implementation LCBGConfiguration

+ (instancetype)sharedConfig {
    static LCBGConfiguration *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[LCBGConfiguration alloc] init];
    });
    return sharedInstance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _backgroundType = [[NSUserDefaults standardUserDefaults] stringForKey:@"appBackground"] ?: @"default";
        _blurEnabled = [[NSUserDefaults standardUserDefaults] boolForKey:@"enableBlurEffect"];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(defaultsDidChange:) name:NSUserDefaultsDidChangeNotification object:nil];
    }
    return self;
}

- (void)defaultsDidChange:(NSNotification *)notification {
    self.backgroundType = [[NSUserDefaults standardUserDefaults] stringForKey:@"appBackground"] ?: @"default";
    self.blurEnabled = [[NSUserDefaults standardUserDefaults] boolForKey:@"enableBlurEffect"];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"LCBG_ShouldRefreshBackground" object:nil];
}

- (UIImage *)backgroundImageForCurrentDevice {
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    NSString *sizeSuffix = @"";
    if (screenSize.height >= 2778) sizeSuffix = @"_1284x2778";
    else if (screenSize.height >= 2556) sizeSuffix = @"_1179x2556";
    else sizeSuffix = @"_1170x2532";
    
    NSString *imageName = [NSString stringWithFormat:@"%@%@.png", self.backgroundType, sizeSuffix];
    NSString *imagePath = [[NSBundle mainBundle] pathForResource:imageName ofType:nil inDirectory:@"Backgrounds"];
    if (imagePath && [[NSFileManager defaultManager] fileExistsAtPath:imagePath]) {
        return [UIImage imageWithContentsOfFile:imagePath];
    }
    return nil;
}

@end

@interface LCBGBackgroundView : UIView
@property (nonatomic, strong) UIImageView *backgroundImageView;
@property (nonatomic, strong) UIVisualEffectView *blurView;
- (void)updateBackground;
@end

@implementation LCBGBackgroundView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupBackground];
    }
    return self;
}

- (void)setupBackground {
    self.userInteractionEnabled = NO;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    
    _backgroundImageView = [[UIImageView alloc] initWithFrame:self.bounds];
    _backgroundImageView.contentMode = UIViewContentModeScaleAspectFill;
    _backgroundImageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_backgroundImageView];
    
    if ([LCBGConfiguration sharedConfig].blurEnabled) {
        UIBlurEffect *blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blurEffect];
        _blurView.frame = self.bounds;
        _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _blurView.alpha = 0.3;
        [self addSubview:_blurView];
    }
    [self updateBackground];
}

- (void)updateBackground {
    LCBGConfiguration *config = [LCBGConfiguration sharedConfig];
    UIImage *bgImage = [config backgroundImageForCurrentDevice];
    if (bgImage) {
        self.backgroundImageView.image = bgImage;
        self.hidden = NO;
    } else {
        self.hidden = YES;
    }
    if (config.blurEnabled && !self.blurView) {
        UIBlurEffect *blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
        self.blurView = [[UIVisualEffectView alloc] initWithEffect:blurEffect];
        self.blurView.frame = self.bounds;
        self.blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.blurView.alpha = 0.3;
        [self addSubview:self.blurView];
    } else if (!config.blurEnabled && self.blurView) {
        [self.blurView removeFromSuperview];
        self.blurView = nil;
    }
}

@end

%hook UIViewController

- (void)viewDidLoad {
    %orig;
    if (![NSStringFromClass([self class]) containsString:@"Extension"] && 
        ![NSStringFromClass([self class]) containsString:@"Share"]) {
        [self lc_addBackgroundIfNeeded];
    }
}

%new
- (void)lc_addBackgroundIfNeeded {
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:%c(LCBGBackgroundView)]) {
            return;
        }
    }
    LCBGBackgroundView *bgView = [[LCBGBackgroundView alloc] initWithFrame:self.view.bounds];
    bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view insertSubview:bgView atIndex:0];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(lc_refreshBackground) name:@"LCBG_ShouldRefreshBackground" object:nil];
}

%new
- (void)lc_refreshBackground {
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:%c(LCBGBackgroundView)]) {
            [(LCBGBackgroundView *)subview updateBackground];
            break;
        }
    }
}

%end

%hook UIHostingController
- (void)viewDidLoad {
    %orig;
    [self lc_addBackgroundIfNeeded];
}
%end

%ctor {
    NSLog(@"[LCBG-Tweak] Loaded!");
    [LCBGConfiguration sharedConfig];
}
