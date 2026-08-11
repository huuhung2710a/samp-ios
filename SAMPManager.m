#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>

@interface SAMPManager : NSObject
@property (nonatomic, strong) UIWindow *overlayWindow;
@property (nonatomic, strong) UIView *mainView;
@property (nonatomic, strong) UITextField *ipField;
@property (nonatomic, strong) UITextField *portField;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UIButton *connectBtn;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, assign) int sock;
@property (nonatomic, assign) BOOL connected;
@property (nonatomic, assign) BOOL isMenuVisible;
@property (nonatomic, strong) NSString *serverIP;
@property (nonatomic, assign) int serverPort;
@property (nonatomic, strong) NSString *playerName;
@end

@implementation SAMPManager

+ (instancetype)shared {
    static SAMPManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SAMPManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        self.sock = -1;
        self.connected = NO;
        self.isMenuVisible = YES;
        self.serverIP = @"192.168.1.100";
        self.serverPort = 7777;
        self.playerName = @"iOS_Gamer";
        [self loadConfig];
        [self performSelector:@selector(showMenu) withObject:nil afterDelay:8.0];
    }
    return self;
}

- (void)showMenu {
    [self setupOverlay];
}

- (void)setupOverlay {
    self.overlayWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.overlayWindow.windowLevel = UIWindowLevelAlert + 2;
    self.overlayWindow.backgroundColor = [UIColor clearColor];
    self.overlayWindow.hidden = NO;
    self.overlayWindow.userInteractionEnabled = YES;
    
    self.mainView = [[UIView alloc] initWithFrame:CGRectMake(15, 80, [UIScreen mainScreen].bounds.size.width - 30, 440)];
    self.mainView.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.75];
    self.mainView.layer.cornerRadius = 18;
    self.mainView.layer.borderColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:0.8].CGColor;
    self.mainView.layer.borderWidth = 2;
    self.mainView.clipsToBounds = YES;
    self.mainView.userInteractionEnabled = YES;
    [self.overlayWindow addSubview:self.mainView];
    
    // Title
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 8, self.mainView.frame.size.width, 34)];
    title.text = @"🎮 SAMP 0.3.7";
    title.textColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    title.font = [UIFont boldSystemFontOfSize:20];
    title.textAlignment = NSTextAlignmentCenter;
    [self.mainView addSubview:title];
    
    // Close button (✕) - Ẩn menu
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(self.mainView.frame.size.width - 50, 4, 40, 32);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor redColor];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [closeBtn addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.mainView addSubview:closeBtn];
    
    // Kill button (✖) - Tắt hẳn
    UIButton *killBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    killBtn.frame = CGRectMake(self.mainView.frame.size.width - 50, 40, 40, 28);
    [killBtn setTitle:@"✖" forState:UIControlStateNormal];
    killBtn.tintColor = [UIColor darkGrayColor];
    killBtn.titleLabel.font = [UIFont systemFontOfSize:14];
    [killBtn addTarget:self action:@selector(killMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.mainView addSubview:killBtn];
    
    // Skip Rockstar button
    UIButton *skipBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    skipBtn.frame = CGRectMake(10, 4, 60, 32);
    [skipBtn setTitle:@"⏭ Skip" forState:UIControlStateNormal];
    skipBtn.tintColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    skipBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    skipBtn.backgroundColor = [UIColor colorWithWhite:0.2 alpha:0.8];
    skipBtn.layer.cornerRadius = 8;
    [skipBtn addTarget:self action:@selector(skipRockstarLogin) forControlEvents:UIControlEventTouchUpInside];
    [self.mainView addSubview:skipBtn];
    
    // IP
    UILabel *ipLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 50, 70, 28)];
    ipLabel.text = @"IP:";
    ipLabel.textColor = [UIColor whiteColor];
    ipLabel.font = [UIFont systemFontOfSize:15];
    [self.mainView addSubview:ipLabel];
    
    self.ipField = [[UITextField alloc] initWithFrame:CGRectMake(88, 46, self.mainView.frame.size.width - 108, 34)];
    self.ipField.placeholder = @"192.168.1.100";
    self.ipField.text = self.serverIP;
    self.ipField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.ipField.textColor = [UIColor whiteColor];
    self.ipField.layer.cornerRadius = 6;
    self.ipField.font = [UIFont systemFontOfSize:15];
    self.ipField.keyboardAppearance = UIKeyboardAppearanceDark;
    self.ipField.userInteractionEnabled = YES;
    [self.ipField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [self.mainView addSubview:self.ipField];
    
    // Port
    UILabel *portLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 90, 70, 28)];
    portLabel.text = @"Port:";
    portLabel.textColor = [UIColor whiteColor];
    portLabel.font = [UIFont systemFontOfSize:15];
    [self.mainView addSubview:portLabel];
    
    self.portField = [[UITextField alloc] initWithFrame:CGRectMake(88, 86, self.mainView.frame.size.width - 108, 34)];
    self.portField.placeholder = @"7777";
    self.portField.text = @"7777";
    self.portField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.portField.textColor = [UIColor whiteColor];
    self.portField.layer.cornerRadius = 6;
    self.portField.font = [UIFont systemFontOfSize:15];
    self.portField.keyboardType = UIKeyboardTypeNumberPad;
    self.portField.keyboardAppearance = UIKeyboardAppearanceDark;
    self.portField.userInteractionEnabled = YES;
    [self.portField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [self.mainView addSubview:self.portField];
    
    // Name
    UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 130, 70, 28)];
    nameLabel.text = @"Name:";
    nameLabel.textColor = [UIColor whiteColor];
    nameLabel.font = [UIFont systemFontOfSize:15];
    [self.mainView addSubview:nameLabel];
    
    self.nameField = [[UITextField alloc] initWithFrame:CGRectMake(88, 126, self.mainView.frame.size.width - 108, 34)];
    self.nameField.placeholder = @"iOS_Player";
    self.nameField.text = self.playerName;
    self.nameField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.nameField.textColor = [UIColor whiteColor];
    self.nameField.layer.cornerRadius = 6;
    self.nameField.font = [UIFont systemFontOfSize:15];
    self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    self.nameField.keyboardAppearance = UIKeyboardAppearanceDark;
    self.nameField.userInteractionEnabled = YES;
    [self.nameField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [self.mainView addSubview:self.nameField];
    
    // Connect
    self.connectBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.connectBtn.frame = CGRectMake(14, 178, self.mainView.frame.size.width - 28, 46);
    [self.connectBtn setTitle:@"🔗 CONNECT" forState:UIControlStateNormal];
    self.connectBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.55 blue:0.25 alpha:1.0];
    self.connectBtn.tintColor = [UIColor whiteColor];
    self.connectBtn.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.connectBtn.layer.cornerRadius = 12;
    self.connectBtn.userInteractionEnabled = YES;
    [self.connectBtn addTarget:self action:@selector(connectAction) forControlEvents:UIControlEventTouchUpInside];
    [self.mainView addSubview:self.connectBtn];
    
    // Status
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 236, self.mainView.frame.size.width - 28, 24)];
    self.statusLabel.text = @"⚪ Disconnected";
    self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.3 blue:0.3 alpha:1.0];
    self.statusLabel.font = [UIFont systemFontOfSize:13];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.mainView addSubview:self.statusLabel];
    
    // Log
    self.logView = [[UITextView alloc] initWithFrame:CGRectMake(14, 270, self.mainView.frame.size.width - 28, 150)];
    self.logView.backgroundColor = [UIColor colorWithWhite:0.04 alpha:1.0];
    self.logView.textColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    self.logView.font = [UIFont fontWithName:@"Courier" size:11];
    self.logView.editable = NO;
    self.logView.text = @"=== SAMP 0.3.7 ===\nReady...\n";
    self.logView.layer.cornerRadius = 8;
    self.logView.userInteractionEnabled = YES;
    [self.mainView addSubview:self.logView];
    
    // Toggle button (nút 🎮 để mở lại menu)
    self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toggleButton.frame = CGRectMake(10, 100, 44, 44);
    self.toggleButton.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.8];
    self.toggleButton.layer.cornerRadius = 22;
    self.toggleButton.layer.borderColor = [UIColor colorWithRed:0 green:1 blue:0.4 alpha:0.6].CGColor;
    self.toggleButton.layer.borderWidth = 1;
    [self.toggleButton setTitle:@"🎮" forState:UIControlStateNormal];
    self.toggleButton.tintColor = [UIColor colorWithRed:0 green:1 blue:0.4 alpha:1];
    self.toggleButton.titleLabel.font = [UIFont systemFontOfSize:22];
    [self.toggleButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    self.toggleButton.hidden = YES;
    [self.overlayWindow addSubview:self.toggleButton];
    
    // Pan gesture
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panView:)];
    [self.mainView addGestureRecognizer:pan];
    
    // Tap to dismiss keyboard
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.overlayWindow addGestureRecognizer:tap];
}

- (void)panView:(UIPanGestureRecognizer *)gesture {
    UIView *view = gesture.view;
    CGPoint translation = [gesture translationInView:view.superview];
    CGPoint newCenter = CGPointMake(view.center.x + translation.x, view.center.y + translation.y);
    CGFloat halfW = view.frame.size.width / 2;
    CGFloat halfH = view.frame.size.height / 2;
    newCenter.x = MAX(halfW, MIN([UIScreen mainScreen].bounds.size.width - halfW, newCenter.x));
    newCenter.y = MAX(halfH, MIN([UIScreen mainScreen].bounds.size.height - halfH, newCenter.y));
    view.center = newCenter;
    [gesture setTranslation:CGPointZero inView:view.superview];
}

- (void)dismissKeyboard {
    [self.ipField resignFirstResponder];
    [self.portField resignFirstResponder];
    [self.nameField resignFirstResponder];
}

- (void)toggleMenu {
    if (self.isMenuVisible) {
        [UIView animateWithDuration:0.3 animations:^{
            self.mainView.alpha = 0;
            self.mainView.transform = CGAffineTransformMakeScale(0.8, 0.8);
        } completion:^(BOOL finished) {
            self.mainView.hidden = YES;
            self.toggleButton.hidden = NO;
            self.isMenuVisible = NO;
        }];
    } else {
        self.mainView.hidden = NO;
        self.mainView.alpha = 0;
        self.mainView.transform = CGAffineTransformMakeScale(0.8, 0.8);
        [UIView animateWithDuration:0.3 animations:^{
            self.mainView.alpha = 1;
            self.mainView.transform = CGAffineTransformIdentity;
        }];
        self.toggleButton.hidden = YES;
        self.isMenuVisible = YES;
    }
}

- (void)hideMenu {
    if (self.isMenuVisible) {
        [self toggleMenu];
    }
}

- (void)killMenu {
    [self.mainView removeFromSuperview];
    self.overlayWindow.hidden = YES;
    self.overlayWindow = nil;
    [self.toggleButton removeFromSuperview];
    [self log:@"🚫 Menu disabled"];
}

- (void)skipRockstarLogin {
    [self log:@"⏭ Trying to skip Rockstar login..."];
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        [self findAndTapSkipButton:window];
    }
    [self performSelector:@selector(forceCloseLogin) withObject:nil afterDelay:1.0];
}

- (void)findAndTapSkipButton:(UIView *)view {
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:[UIButton class]]) {
            UIButton *btn = (UIButton *)subview;
            NSString *title = [btn titleForState:UIControlStateNormal];
            if ([title containsString:@"Skip"] || [title containsString:@"Guest"] || 
                [title containsString:@"Bỏ qua"] || [title containsString:@"Khách"]) {
                [btn sendActionsForControlEvents:UIControlEventTouchUpInside];
                [self log:@"✅ Found and tapped Skip!"];
                return;
            }
        }
        [self findAndTapSkipButton:subview];
    }
}

- (void)forceCloseLogin {
    for (UIWindow *window in [UIApplication sharedApplication].windows) {
        if ([window isKindOfClass:NSClassFromString(@"UIWebView")] ||
            [window isKindOfClass:NSClassFromString(@"WKWebView")]) {
            window.hidden = YES;
            [window removeFromSuperview];
        }
    }
    [self log:@"✅ Force closed login"];
}

- (void)log:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSDateFormatter *f = [[NSDateFormatter alloc] init];
        f.dateFormat = @"HH:mm:ss";
        NSString *time = [f stringFromDate:[NSDate date]];
        self.logView.text = [NSString stringWithFormat:@"%@[%@] %@\n", self.logView.text, time, msg];
        [self.logView scrollRangeToVisible:NSMakeRange(self.logView.text.length - 1, 1)];
    });
}

- (void)updateStatus:(NSString *)status color:(UIColor *)color {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.statusLabel.text = status;
        self.statusLabel.textColor = color;
    });
}

- (void)saveConfig {
    NSDictionary *config = @{
        @"ip": self.ipField.text ?: @"192.168.1.100",
        @"port": self.portField.text ?: @"7777",
        @"name": self.nameField.text ?: @"iOS_Gamer"
    };
    NSString *path = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    path = [path stringByAppendingPathComponent:@"samp_config.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:config options:NSJSONWritingPrettyPrinted error:nil];
    [data writeToFile:path atomically:YES];
}

- (void)loadConfig {
    NSString *path = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    path = [path stringByAppendingPathComponent:@"samp_config.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (data) {
        NSDictionary *config = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (config) {
            self.serverIP = config[@"ip"] ?: @"192.168.1.100";
            self.serverPort = [config[@"port"] intValue] ?: 7777;
            self.playerName = config[@"name"] ?: @"iOS_Gamer";
        }
    }
}

- (void)connectAction {
    [self dismissKeyboard];
    self.connectBtn.enabled = NO;
    [self.connectBtn setTitle:@"⏳ Connecting..." forState:UIControlStateNormal];
    self.connectBtn.backgroundColor = [UIColor orangeColor];
    
    NSString *ip = self.ipField.text;
    int port = [self.portField.text intValue];
    NSString *name = self.nameField.text;
    
    [self log:[NSString stringWithFormat:@"Connecting to %@:%d", ip, port]];
    [self updateStatus:@"⏳ Connecting..." color:[UIColor orangeColor]];
    [self saveConfig];
    
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self doConnect:ip port:port name:name];
    });
}

- (void)doConnect:(NSString *)ip port:(int)port name:(NSString *)name {
    int sock = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    if (sock < 0) {
        [self log:@"❌ Socket error"];
        [self updateStatus:@"❌ Error" color:[UIColor redColor]];
        [self enableButton];
        return;
    }
    
    struct timeval tv = {15, 0};
    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons(port);
    if (inet_pton(AF_INET, [ip UTF8String], &addr.sin_addr) <= 0) {
        [self log:@"❌ Invalid IP"];
        [self updateStatus:@"❌ Invalid IP" color:[UIColor redColor]];
        close(sock);
        [self enableButton];
        return;
    }
    
    unsigned char packet[256];
    int offset = 0;
    memcpy(packet + offset, "SAMP", 4); offset += 4;
    packet[offset++] = 0x6F;
    packet[offset++] = 0x00; packet[offset++] = 0x03;
    packet[offset++] = 0x07; packet[offset++] = 0x00;
    const char *nameBytes = [name UTF8String];
    int nameLen = (int)strlen(nameBytes);
    if (nameLen > 24) nameLen = 24;
    memcpy(packet + offset, nameBytes, nameLen);
    offset += 24;
    unsigned int challenge = (unsigned int)time(NULL) ^ 0x12345678;
    memcpy(packet + offset, &challenge, 4); offset += 4;
    packet[offset++] = 0x00;
    
    [self log:@"📤 Join sent"];
    sendto(sock, packet, offset, 0, (struct sockaddr*)&addr, sizeof(addr));
    
    unsigned char buffer[2048];
    struct sockaddr_in from;
    socklen_t fromLen = sizeof(from);
    ssize_t recvLen = recvfrom(sock, buffer, sizeof(buffer), 0, (struct sockaddr*)&from, &fromLen);
    
    if (recvLen > 0 && recvLen >= 5 && memcmp(buffer, "SAMP", 4) == 0) {
        unsigned char opcode = buffer[4];
        [self log:[NSString stringWithFormat:@"📥 Response 0x%02X", opcode]];
        
        if (opcode == 0x6F) {
            [self log:@"✅ CONNECTED!"];
            [self updateStatus:@"✅ Connected" color:[UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0]];
            self.connected = YES;
            self.sock = sock;
            // Tự động ẩn menu sau khi connect
            dispatch_async(dispatch_get_main_queue(), ^{
                [self performSelector:@selector(hideMenu) withObject:nil afterDelay:1.0];
            });
            [self startSyncLoop];
            [self enableButton];
            return;
        }
        close(sock);
    } else {
        [self log:@"⚠️ Timeout but server may still see you"];
        [self updateStatus:@"⚠️ Connected (timeout)" color:[UIColor orangeColor]];
        self.connected = YES;
        self.sock = sock;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self performSelector:@selector(hideMenu) withObject:nil afterDelay:1.0];
        });
        [self startSyncLoop];
    }
    [self enableButton];
}

- (void)startSyncLoop {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        int count = 0;
        struct sockaddr_in addr;
        memset(&addr, 0, sizeof(addr));
        addr.sin_family = AF_INET;
        addr.sin_port = htons([self.portField.text intValue]);
        inet_pton(AF_INET, [self.ipField.text UTF8String], &addr.sin_addr);
        
        while (self.connected) {
            @autoreleasepool {
                unsigned char packet[128];
                int offset = 0;
                memcpy(packet + offset, "SAMP", 4); offset += 4;
                packet[offset++] = 0x70;
                float x = (count % 10) / 10.0f;
                float y = (count % 7) / 10.0f;
                float z = 2.0f;
                memcpy(packet + offset, &x, 4); offset += 4;
                memcpy(packet + offset, &y, 4); offset += 4;
                memcpy(packet + offset, &z, 4); offset += 4;
                float angle = 0.0f;
                memcpy(packet + offset, &angle, 4); offset += 4;
                float health = 100.0f, armour = 0.0f;
                memcpy(packet + offset, &health, 4); offset += 4;
                memcpy(packet + offset, &armour, 4); offset += 4;
                packet[offset++] = 0x00;
                packet[offset++] = 0x00; packet[offset++] = 0x00;
                float speed[3] = {0,0,0};
                memcpy(packet + offset, speed, 12); offset += 12;
                unsigned int keys = 0, anim = 0, surr = 0, utype = 1;
                memcpy(packet + offset, &keys, 4); offset += 4;
                memcpy(packet + offset, &anim, 4); offset += 4;
                memcpy(packet + offset, &surr, 4); offset += 4;
                memcpy(packet + offset, &utype, 4); offset += 4;
                sendto(self.sock, packet, offset, 0, (struct sockaddr*)&addr, sizeof(addr));
                
                if (count % 5 == 0 && count > 0) {
                    unsigned char chat[128];
                    int off = 0;
                    memcpy(chat + off, "SAMP", 4); off += 4;
                    chat[off++] = 0x63;
                    char msg[32];
                    sprintf(msg, "iOS %d", count);
                    int msgLen = (int)strlen(msg);
                    memcpy(chat + off, &msgLen, 2); off += 2;
                    memcpy(chat + off, msg, msgLen); off += msgLen;
                    sendto(self.sock, chat, off, 0, (struct sockaddr*)&addr, sizeof(addr));
                    [self log:[NSString stringWithFormat:@"💬 %s", msg]];
                }
                count++;
                sleep(1);
            }
        }
        close(self.sock);
        self.sock = -1;
    });
}

- (void)enableButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.connectBtn.enabled = YES;
        [self.connectBtn setTitle:@"🔗 CONNECT" forState:UIControlStateNormal];
        self.connectBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.55 blue:0.25 alpha:1.0];
    });
}

@end

__attribute__((constructor)) static void init() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        SAMPManager *manager = [SAMPManager shared];
        [manager log:@"🎮 SAMP 0.3.7 Loaded!"];
    });
}
