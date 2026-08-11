#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <pthread.h>

@interface SAMPManager : NSObject
@property (nonatomic, strong) UIWindow *overlayWindow;
@property (nonatomic, strong) UITextField *ipField;
@property (nonatomic, strong) UITextField *portField;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UIButton *connectBtn;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, strong) UIButton *toggleBtn;
@property (nonatomic, assign) int sock;
@property (nonatomic, assign) BOOL connected;
@property (nonatomic, assign) BOOL menuVisible;
@property (nonatomic, assign) int syncCount;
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
        self.menuVisible = YES;
        self.syncCount = 0;
        self.serverIP = @"192.168.1.100";
        self.serverPort = 7777;
        self.playerName = @"iOS_Gamer";
        [self loadConfig];
        [self setupOverlay];
    }
    return self;
}

- (void)setupOverlay {
    self.overlayWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.overlayWindow.windowLevel = UIWindowLevelAlert + 2;
    self.overlayWindow.backgroundColor = [UIColor clearColor];
    self.overlayWindow.hidden = NO;
    self.overlayWindow.userInteractionEnabled = YES;
    
    UIView *mainView = [[UIView alloc] initWithFrame:CGRectMake(12, 50, [UIScreen mainScreen].bounds.size.width - 24, 490)];
    mainView.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.94];
    mainView.layer.cornerRadius = 18;
    mainView.layer.borderColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:0.8].CGColor;
    mainView.layer.borderWidth = 2;
    mainView.clipsToBounds = YES;
    mainView.tag = 1001;
    [self.overlayWindow addSubview:mainView];
    
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 8, mainView.frame.size.width, 36)];
    title.text = @"🎮 SAMP 0.3.7 Multiplayer";
    title.textColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    title.font = [UIFont boldSystemFontOfSize:20];
    title.textAlignment = NSTextAlignmentCenter;
    [mainView addSubview:title];
    
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(mainView.frame.size.width - 46, 4, 38, 32);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor redColor];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    [mainView addSubview:closeBtn];
    
    UILabel *ipLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 56, 70, 28)];
    ipLabel.text = @"IP:";
    ipLabel.textColor = [UIColor whiteColor];
    ipLabel.font = [UIFont systemFontOfSize:15];
    [mainView addSubview:ipLabel];
    
    self.ipField = [[UITextField alloc] initWithFrame:CGRectMake(88, 52, mainView.frame.size.width - 108, 34)];
    self.ipField.placeholder = @"192.168.1.100";
    self.ipField.text = self.serverIP;
    self.ipField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.ipField.textColor = [UIColor whiteColor];
    self.ipField.layer.cornerRadius = 6;
    self.ipField.font = [UIFont systemFontOfSize:15];
    self.ipField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.ipField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [mainView addSubview:self.ipField];
    
    UILabel *portLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 96, 70, 28)];
    portLabel.text = @"Port:";
    portLabel.textColor = [UIColor whiteColor];
    portLabel.font = [UIFont systemFontOfSize:15];
    [mainView addSubview:portLabel];
    
    self.portField = [[UITextField alloc] initWithFrame:CGRectMake(88, 92, mainView.frame.size.width - 108, 34)];
    self.portField.placeholder = @"7777";
    self.portField.text = @"7777";
    self.portField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.portField.textColor = [UIColor whiteColor];
    self.portField.layer.cornerRadius = 6;
    self.portField.font = [UIFont systemFontOfSize:15];
    self.portField.keyboardType = UIKeyboardTypeNumberPad;
    self.portField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.portField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [mainView addSubview:self.portField];
    
    UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 136, 70, 28)];
    nameLabel.text = @"Name:";
    nameLabel.textColor = [UIColor whiteColor];
    nameLabel.font = [UIFont systemFontOfSize:15];
    [mainView addSubview:nameLabel];
    
    self.nameField = [[UITextField alloc] initWithFrame:CGRectMake(88, 132, mainView.frame.size.width - 108, 34)];
    self.nameField.placeholder = @"iOS_Player";
    self.nameField.text = self.playerName;
    self.nameField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    self.nameField.textColor = [UIColor whiteColor];
    self.nameField.layer.cornerRadius = 6;
    self.nameField.font = [UIFont systemFontOfSize:15];
    self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    self.nameField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.nameField addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventEditingChanged];
    [mainView addSubview:self.nameField];
    
    self.connectBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.connectBtn.frame = CGRectMake(14, 184, mainView.frame.size.width - 28, 46);
    [self.connectBtn setTitle:@"🔗 CONNECT TO SERVER" forState:UIControlStateNormal];
    self.connectBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.55 blue:0.25 alpha:1.0];
    self.connectBtn.tintColor = [UIColor whiteColor];
    self.connectBtn.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.connectBtn.layer.cornerRadius = 12;
    [self.connectBtn addTarget:self action:@selector(connectAction) forControlEvents:UIControlEventTouchUpInside];
    [mainView addSubview:self.connectBtn];
    
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 242, mainView.frame.size.width - 28, 24)];
    self.statusLabel.text = @"⚪ Disconnected";
    self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.3 blue:0.3 alpha:1.0];
    self.statusLabel.font = [UIFont systemFontOfSize:13];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [mainView addSubview:self.statusLabel];
    
    self.logView = [[UITextView alloc] initWithFrame:CGRectMake(14, 276, mainView.frame.size.width - 28, 190)];
    self.logView.backgroundColor = [UIColor colorWithWhite:0.04 alpha:1.0];
    self.logView.textColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    self.logView.font = [UIFont fontWithName:@"Courier" size:11];
    self.logView.editable = NO;
    self.logView.text = @"=== SAMP 0.3.7 Client ===\nReady to connect...\n";
    self.logView.layer.cornerRadius = 8;
    [mainView addSubview:self.logView];
    
    self.toggleBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toggleBtn.frame = CGRectMake(10, 55, 44, 44);
    self.toggleBtn.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.85];
    self.toggleBtn.layer.cornerRadius = 22;
    self.toggleBtn.layer.borderColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:0.6].CGColor;
    self.toggleBtn.layer.borderWidth = 1;
    [self.toggleBtn setTitle:@"🎮" forState:UIControlStateNormal];
    self.toggleBtn.tintColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0];
    self.toggleBtn.titleLabel.font = [UIFont systemFontOfSize:22];
    [self.toggleBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    self.toggleBtn.hidden = YES;
    self.toggleBtn.tag = 999;
    [self.overlayWindow addSubview:self.toggleBtn];
    
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panOverlay:)];
    [mainView addGestureRecognizer:pan];
    
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.cancelsTouchesInView = NO;
    [self.overlayWindow addGestureRecognizer:tap];
}

- (void)panOverlay:(UIPanGestureRecognizer *)gesture {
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
    UIView *mainView = [self.overlayWindow viewWithTag:1001];
    if (self.menuVisible) {
        mainView.hidden = YES;
        self.toggleBtn.hidden = NO;
        self.menuVisible = NO;
    } else {
        mainView.hidden = NO;
        self.toggleBtn.hidden = YES;
        self.menuVisible = YES;
    }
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
    
    [self log:[NSString stringWithFormat:@"Connecting to %@:%d as %@", ip, port, name]];
    [self updateStatus:@"⏳ Connecting..." color:[UIColor orangeColor]];
    [self saveConfig];
    
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self doConnect:ip port:port name:name];
    });
}

- (void)doConnect:(NSString *)ip port:(int)port name:(NSString *)name {
    int sock = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    if (sock < 0) {
        [self log:@"❌ Cannot create socket"];
        [self updateStatus:@"❌ Socket error" color:[UIColor redColor]];
        [self enableButton];
        return;
    }
    
    struct timeval tv = {3, 0};
    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons(port);
    if (inet_pton(AF_INET, [ip UTF8String], &addr.sin_addr) <= 0) {
        [self log:@"❌ Invalid IP address"];
        [self updateStatus:@"❌ Invalid IP" color:[UIColor redColor]];
        close(sock);
        [self enableButton];
        return;
    }
    
    unsigned char packet[256];
    int offset = 0;
    memcpy(packet + offset, "SAMP", 4); offset += 4;
    packet[offset++] = 0x6F;
    packet[offset++] = 0x00;
    packet[offset++] = 0x03;
    packet[offset++] = 0x07;
    packet[offset++] = 0x00;
    const char *nameBytes = [name UTF8String];
    int nameLen = (int)strlen(nameBytes);
    if (nameLen > 24) nameLen = 24;
    memcpy(packet + offset, nameBytes, nameLen);
    offset += 24;
    unsigned int challenge = (unsigned int)time(NULL) ^ 0x12345678;
    memcpy(packet + offset, &challenge, 4); offset += 4;
    packet[offset++] = 0x00;
    
    [self log:@"📤 Sending join packet..."];
    ssize_t sent = sendto(sock, packet, offset, 0, (struct sockaddr*)&addr, sizeof(addr));
    if (sent < 0) {
        [self log:@"❌ Send failed"];
        [self updateStatus:@"❌ Send error" color:[UIColor redColor]];
        close(sock);
        [self enableButton];
        return;
    }
    
    unsigned char buffer[2048];
    struct sockaddr_in from;
    socklen_t fromLen = sizeof(from);
    ssize_t recvLen = recvfrom(sock, buffer, sizeof(buffer), 0, (struct sockaddr*)&from, &fromLen);
    
    if (recvLen > 0 && recvLen >= 5 && memcmp(buffer, "SAMP", 4) == 0) {
        unsigned char opcode = buffer[4];
        [self log:[NSString stringWithFormat:@"📥 Response opcode: 0x%02X", opcode]];
        
        if (opcode == 0x6F) {
            [self log:@"✅ CONNECTED SUCCESSFULLY!"];
            [self updateStatus:@"✅ Connected" color:[UIColor colorWithRed:0.0 green:1.0 blue:0.4 alpha:1.0]];
            self.connected = YES;
            self.sock = sock;
            self.serverIP = ip;
            self.serverPort = port;
            self.playerName = name;
            [self startSyncLoop];
            return;
        } else if (opcode == 0x6E) {
            [self log:@"📊 Server stats received"];
        } else {
            [self log:[NSString stringWithFormat:@"⚠️ Unknown opcode: 0x%02X", opcode]];
        }
        close(sock);
    } else {
        [self log:@"❌ No response / Timeout"];
        [self updateStatus:@"❌ Timeout" color:[UIColor redColor]];
        close(sock);
    }
    [self enableButton];
}

- (void)startSyncLoop {
    self.syncCount = 0;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        while (self.connected) {
            @autoreleasepool {
                [self sendSyncPacket];
                self.syncCount++;
                sleep(1);
            }
        }
    });
}

- (void)sendSyncPacket {
    if (!self.connected || self.sock < 0) return;
    
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons(self.serverPort);
    inet_pton(AF_INET, [self.serverIP UTF8String], &addr.sin_addr);
    
    unsigned char packet[128];
    int offset = 0;
    memcpy(packet + offset, "SAMP", 4); offset += 4;
    packet[offset++] = 0x70;
    
    float x = (self.syncCount % 10) / 10.0f;
    float y = (self.syncCount % 7) / 10.0f;
    float z = 2.0f;
    memcpy(packet + offset, &x, 4); offset += 4;
    memcpy(packet + offset, &y, 4); offset += 4;
    memcpy(packet + offset, &z, 4); offset += 4;
    
    float angle = 0.0f;
    memcpy(packet + offset, &angle, 4); offset += 4;
    
    float health = 100.0f;
    float armour = 0.0f;
    memcpy(packet + offset, &health, 4); offset += 4;
    memcpy(packet + offset, &armour, 4); offset += 4;
    
    packet[offset++] = 0x00;
    packet[offset++] = 0x00;
    packet[offset++] = 0x00;
    
    float speed[3] = {0.0f, 0.0f, 0.0f};
    memcpy(packet + offset, speed, 12); offset += 12;
    
    unsigned int keys = 0, anim = 0, surrender = 0, updateType = 1;
    memcpy(packet + offset, &keys, 4); offset += 4;
    memcpy(packet + offset, &anim, 4); offset += 4;
    memcpy(packet + offset, &surrender, 4); offset += 4;
    memcpy(packet + offset, &updateType, 4); offset += 4;
    
    sendto(self.sock, packet, offset, 0, (struct sockaddr*)&addr, sizeof(addr));
    
    if (self.syncCount % 5 == 0 && self.syncCount > 0) {
        unsigned char chat[128];
        int off = 0;
        memcpy(chat + off, "SAMP", 4); off += 4;
        chat[off++] = 0x63;
        char msg[32];
        sprintf(msg, "iOS %d", self.syncCount);
        int msgLen = (int)strlen(msg);
        memcpy(chat + off, &msgLen, 2); off += 2;
        memcpy(chat + off, msg, msgLen); off += msgLen;
        sendto(self.sock, chat, off, 0, (struct sockaddr*)&addr, sizeof(addr));
        [self log:[NSString stringWithFormat:@"💬 Chat: %s", msg]];
    }
    
    if (self.syncCount % 10 == 0 && self.syncCount > 0) {
        [self log:[NSString stringWithFormat:@"📤 Sync #%d", self.syncCount]];
    }
}

- (void)enableButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.connectBtn.enabled = YES;
        [self.connectBtn setTitle:@"🔗 CONNECT TO SERVER" forState:UIControlStateNormal];
        self.connectBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.55 blue:0.25 alpha:1.0];
    });
}

- (void)disconnect {
    self.connected = NO;
    if (self.sock > 0) {
        close(self.sock);
        self.sock = -1;
    }
    [self updateStatus:@"⚪ Disconnected" color:[UIColor colorWithRed:1.0 green:0.3 blue:0.3 alpha:1.0]];
    [self log:@"🛑 Disconnected"];
}

@end

__attribute__((constructor)) static void init() {
    dispatch_async(dispatch_get_main_queue(), ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            SAMPManager *manager = [SAMPManager shared];
            [manager log:@"🎮 SAMP 0.3.7 Loaded!"];
        });
    });
}
