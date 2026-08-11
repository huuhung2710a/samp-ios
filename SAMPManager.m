#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>

@interface SAMPManager : UIViewController
@property (nonatomic, strong) UITextField *ipField;
@property (nonatomic, strong) UITextField *portField;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UIButton *connectBtn;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, assign) int sock;
@property (nonatomic, assign) BOOL connected;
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

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.92];
    self.view.layer.cornerRadius = 16;
    self.view.frame = CGRectMake(15, 50, [UIScreen mainScreen].bounds.size.width - 30, 470);
    
    // Title
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 8, self.view.frame.size.width, 34)];
    title.text = @"🎮 SAMP 0.3.7";
    title.textColor = [UIColor colorWithRed:0 green:1 blue:0.4 alpha:1];
    title.font = [UIFont boldSystemFontOfSize:20];
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];
    
    // Close button
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(self.view.frame.size.width - 44, 4, 36, 30);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor redColor];
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:closeBtn];
    
    // IP
    UILabel *ipLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 52, 70, 26)];
    ipLabel.text = @"IP:";
    ipLabel.textColor = [UIColor whiteColor];
    ipLabel.font = [UIFont systemFontOfSize:15];
    [self.view addSubview:ipLabel];
    
    self.ipField = [[UITextField alloc] initWithFrame:CGRectMake(85, 48, self.view.frame.size.width - 105, 34)];
    self.ipField.placeholder = @"192.168.1.100";
    self.ipField.text = @"192.168.1.100";
    self.ipField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1];
    self.ipField.textColor = [UIColor whiteColor];
    self.ipField.layer.cornerRadius = 6;
    self.ipField.font = [UIFont systemFontOfSize:15];
    self.ipField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.view addSubview:self.ipField];
    
    // Port
    UILabel *portLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 92, 70, 26)];
    portLabel.text = @"Port:";
    portLabel.textColor = [UIColor whiteColor];
    portLabel.font = [UIFont systemFontOfSize:15];
    [self.view addSubview:portLabel];
    
    self.portField = [[UITextField alloc] initWithFrame:CGRectMake(85, 88, self.view.frame.size.width - 105, 34)];
    self.portField.placeholder = @"7777";
    self.portField.text = @"7777";
    self.portField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1];
    self.portField.textColor = [UIColor whiteColor];
    self.portField.layer.cornerRadius = 6;
    self.portField.font = [UIFont systemFontOfSize:15];
    self.portField.keyboardType = UIKeyboardTypeNumberPad;
    self.portField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.view addSubview:self.portField];
    
    // Name
    UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 132, 70, 26)];
    nameLabel.text = @"Name:";
    nameLabel.textColor = [UIColor whiteColor];
    nameLabel.font = [UIFont systemFontOfSize:15];
    [self.view addSubview:nameLabel];
    
    self.nameField = [[UITextField alloc] initWithFrame:CGRectMake(85, 128, self.view.frame.size.width - 105, 34)];
    self.nameField.placeholder = @"iOS_Player";
    self.nameField.text = @"iOS_Gamer";
    self.nameField.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1];
    self.nameField.textColor = [UIColor whiteColor];
    self.nameField.layer.cornerRadius = 6;
    self.nameField.font = [UIFont systemFontOfSize:15];
    self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    self.nameField.keyboardAppearance = UIKeyboardAppearanceDark;
    [self.view addSubview:self.nameField];
    
    // Connect button
    self.connectBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.connectBtn.frame = CGRectMake(15, 178, self.view.frame.size.width - 30, 44);
    [self.connectBtn setTitle:@"🔗 CONNECT" forState:UIControlStateNormal];
    self.connectBtn.backgroundColor = [UIColor colorWithRed:0 green:0.6 blue:0.3 alpha:1];
    self.connectBtn.tintColor = [UIColor whiteColor];
    self.connectBtn.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.connectBtn.layer.cornerRadius = 10;
    [self.connectBtn addTarget:self action:@selector(connectAction) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.connectBtn];
    
    // Status
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 234, self.view.frame.size.width - 30, 24)];
    self.statusLabel.text = @"⚪ Disconnected";
    self.statusLabel.textColor = [UIColor colorWithRed:1 green:0.4 blue:0.4 alpha:1];
    self.statusLabel.font = [UIFont systemFontOfSize:13];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];
    
    // Log
    self.logView = [[UITextView alloc] initWithFrame:CGRectMake(15, 268, self.view.frame.size.width - 30, 178)];
    self.logView.backgroundColor = [UIColor colorWithWhite:0.05 alpha:1];
    self.logView.textColor = [UIColor colorWithRed:0 green:1 blue:0.4 alpha:1];
    self.logView.font = [UIFont fontWithName:@"Courier" size:11];
    self.logView.editable = NO;
    self.logView.text = @"=== SAMP Client ===\nReady...\n";
    self.logView.layer.cornerRadius = 6;
    [self.view addSubview:self.logView];
    
    // Load config
    [self loadConfig];
}

- (void)closeMenu {
    self.view.hidden = YES;
    // Show toggle button
    UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
    toggle.frame = CGRectMake(10, 50, 40, 40);
    toggle.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.7];
    toggle.layer.cornerRadius = 20;
    [toggle setTitle:@"🎮" forState:UIControlStateNormal];
    toggle.tintColor = [UIColor colorWithRed:0 green:1 blue:0.4 alpha:1];
    toggle.titleLabel.font = [UIFont systemFontOfSize:20];
    [toggle addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
    toggle.tag = 999;
    [self.view.superview addSubview:toggle];
}

- (void)showMenu {
    UIView *toggle = [self.view.superview viewWithTag:999];
    if (toggle) [toggle removeFromSuperview];
    self.view.hidden = NO;
}

- (void)log:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSDateFormatter *f = [[NSDateFormatter alloc] init];
        f.dateFormat = @"HH:mm:ss";
        self.logView.text = [NSString stringWithFormat:@"%@[%@] %@\n", self.logView.text, [f stringFromDate:[NSDate date]], msg];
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
    NSDictionary *cfg = @{
        @"ip": self.ipField.text ?: @"192.168.1.100",
        @"port": self.portField.text ?: @"7777",
        @"name": self.nameField.text ?: @"iOS_Gamer"
    };
    NSString *path = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    path = [path stringByAppendingPathComponent:@"samp_config.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:cfg options:NSJSONWritingPrettyPrinted error:nil];
    [data writeToFile:path atomically:YES];
}

- (void)loadConfig {
    NSString *path = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    path = [path stringByAppendingPathComponent:@"samp_config.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (data) {
        NSDictionary *cfg = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (cfg) {
            self.ipField.text = cfg[@"ip"] ?: @"192.168.1.100";
            self.portField.text = cfg[@"port"] ?: @"7777";
            self.nameField.text = cfg[@"name"] ?: @"iOS_Gamer";
        }
    }
}

- (void)connectAction {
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
    
    struct timeval tv = {3, 0};
    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    
    struct sockaddr_in addr;
    addr.sin_family = AF_INET;
    addr.sin_port = htons(port);
    inet_pton(AF_INET, [ip UTF8String], &addr.sin_addr);
    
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
    
    unsigned char buffer[1024];
    struct sockaddr_in from;
    socklen_t fromLen = sizeof(from);
    ssize_t recvLen = recvfrom(sock, buffer, sizeof(buffer), 0, (struct sockaddr*)&from, &fromLen);
    
    if (recvLen > 0 && recvLen >= 5 && memcmp(buffer, "SAMP", 4) == 0) {
        if (buffer[4] == 0x6F) {
            [self log:@"✅ CONNECTED!"];
            [self updateStatus:@"✅ Connected" color:[UIColor colorWithRed:0 green:1 blue:0.4 alpha:1]];
            self.connected = YES;
            self.sock = sock;
            [self startSyncLoop:sock ip:ip port:port];
        } else {
            [self log:[NSString stringWithFormat:@"⚠️ 0x%02X", buffer[4]]];
            close(sock);
        }
    } else {
        [self log:@"❌ Timeout"];
        [self updateStatus:@"❌ Timeout" color:[UIColor redColor]];
        close(sock);
    }
    [self enableButton];
}

- (void)startSyncLoop:(int)sock ip:(NSString *)ip port:(int)port {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        int count = 0;
        struct sockaddr_in addr;
        addr.sin_family = AF_INET;
        addr.sin_port = htons(port);
        inet_pton(AF_INET, [ip UTF8String], &addr.sin_addr);
        while (self.connected && count < 30) {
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
            sendto(sock, packet, offset, 0, (struct sockaddr*)&addr, sizeof(addr));
            [self log:[NSString stringWithFormat:@"📤 Sync #%d", count+1]];
            if (count % 5 == 0) {
                unsigned char chat[128];
                int off = 0;
                memcpy(chat + off, "SAMP", 4); off += 4;
                chat[off++] = 0x63;
                char msg[32];
                sprintf(msg, "iOS %d", count);
                int msgLen = (int)strlen(msg);
                memcpy(chat + off, &msgLen, 2); off += 2;
                memcpy(chat + off, msg, msgLen); off += msgLen;
                sendto(sock, chat, off, 0, (struct sockaddr*)&addr, sizeof(addr));
                [self log:[NSString stringWithFormat:@"💬 %s", msg]];
            }
            count++;
            sleep(1);
        }
        [self log:@"🛑 Done"];
        close(sock);
        self.sock = -1;
        self.connected = NO;
        [self updateStatus:@"⚪ Disconnected" color:[UIColor colorWithRed:1 green:0.4 blue:0.4 alpha:1]];
    });
}

- (void)enableButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.connectBtn.enabled = YES;
        [self.connectBtn setTitle:@"🔗 CONNECT" forState:UIControlStateNormal];
        self.connectBtn.backgroundColor = [UIColor colorWithRed:0 green:0.6 blue:0.3 alpha:1];
    });
}
@end

// Auto show
__attribute__((constructor)) static void init() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        win.windowLevel = UIWindowLevelAlert + 1;
        win.backgroundColor = [UIColor clearColor];
        win.hidden = NO;
        SAMPManager *vc = [SAMPManager shared];
        win.rootViewController = vc;
        [vc log:@"🎮 SAMP Loaded!"];
    });
}