#import <Cocoa/Cocoa.h>
#import <IOKit/IOKitLib.h>

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property NSStatusItem *statusItem;
@property NSMenuItem *stateItem, *batteryItem, *inputItem, *loadItem;
@property NSMenuItem *healthItem, *temperatureItem, *capacityItem, *designItem, *cycleItem;
@property NSMenuItem *hybridModeItem, *powerModeItem, *batteryModeItem, *helperItem;
@property NSString *selectedMode;
@property BOOL hasPreviousConnection, previousConnected, isAnimating;
@property NSInteger animationGeneration;
@property NSTimer *waitingTimer;
@property NSDate *waitingDeadline;
@property NSInteger waitingFrame, latestPercentage;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    self.statusItem.button.imagePosition = NSImageLeft;
    self.statusItem.button.toolTip = @"ChargeWatt — Live charging power";
    NSMenu *menu = [NSMenu new];
    menu.autoenablesItems = NO;
    self.stateItem = [[NSMenuItem alloc] initWithTitle:@"Reading power data…" action:nil keyEquivalent:@""];
    self.batteryItem = [[NSMenuItem alloc] initWithTitle:@"Battery power: —" action:nil keyEquivalent:@""];
    self.inputItem = [[NSMenuItem alloc] initWithTitle:@"Adapter input: —" action:nil keyEquivalent:@""];
    self.loadItem = [[NSMenuItem alloc] initWithTitle:@"System load: —" action:nil keyEquivalent:@""];
    self.healthItem = [[NSMenuItem alloc] initWithTitle:@"Battery health: —" action:nil keyEquivalent:@""];
    self.temperatureItem = [[NSMenuItem alloc] initWithTitle:@"Battery temperature: —" action:nil keyEquivalent:@""];
    self.capacityItem = [[NSMenuItem alloc] initWithTitle:@"Full charge capacity: —" action:nil keyEquivalent:@""];
    self.designItem = [[NSMenuItem alloc] initWithTitle:@"Design capacity: —" action:nil keyEquivalent:@""];
    self.cycleItem = [[NSMenuItem alloc] initWithTitle:@"Cycle count: —" action:nil keyEquivalent:@""];
    self.stateItem.enabled = YES;
    self.batteryItem.enabled = YES; self.inputItem.enabled = YES; self.loadItem.enabled = YES;
    self.healthItem.enabled = YES; self.temperatureItem.enabled = YES; self.capacityItem.enabled = YES; self.designItem.enabled = YES; self.cycleItem.enabled = YES;
    [menu addItem:self.stateItem]; [menu addItem:NSMenuItem.separatorItem];

    NSMenuItem *powerDetails = [[NSMenuItem alloc] initWithTitle:@"Power Details" action:nil keyEquivalent:@""];
    NSMenu *powerDetailsMenu = [NSMenu new]; powerDetailsMenu.autoenablesItems = NO;
    [powerDetailsMenu addItem:self.batteryItem]; [powerDetailsMenu addItem:self.inputItem]; [powerDetailsMenu addItem:self.loadItem];
    powerDetails.submenu = powerDetailsMenu; powerDetails.enabled = YES; [menu addItem:powerDetails];

    NSMenuItem *batteryHealth = [[NSMenuItem alloc] initWithTitle:@"Battery Health" action:nil keyEquivalent:@""];
    NSMenu *batteryHealthMenu = [NSMenu new]; batteryHealthMenu.autoenablesItems = NO;
    [batteryHealthMenu addItem:self.healthItem]; [batteryHealthMenu addItem:self.temperatureItem]; [batteryHealthMenu addItem:self.capacityItem]; [batteryHealthMenu addItem:self.designItem]; [batteryHealthMenu addItem:self.cycleItem];
    batteryHealth.submenu = batteryHealthMenu; batteryHealth.enabled = YES; [menu addItem:batteryHealth];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *modes = [[NSMenuItem alloc] initWithTitle:@"Power Mode" action:nil keyEquivalent:@""];
    NSMenu *modeMenu = [NSMenu new]; modeMenu.autoenablesItems = NO;
    self.hybridModeItem = [self modeItem:@"Hybrid (System Default)" mode:@"hybrid"];
    self.powerModeItem = [self modeItem:@"Power Supply Only" mode:@"power"];
    self.batteryModeItem = [self modeItem:@"Battery Only" mode:@"battery"];
    [modeMenu addItem:self.hybridModeItem]; [modeMenu addItem:self.powerModeItem]; [modeMenu addItem:self.batteryModeItem];
    modes.submenu = modeMenu; [menu addItem:modes];
    self.helperItem = [[NSMenuItem alloc] initWithTitle:@"Install Advanced Mode Helper…" action:@selector(installHelper) keyEquivalent:@""];
    self.helperItem.target = self; [menu addItem:self.helperItem];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *refresh = [[NSMenuItem alloc] initWithTitle:@"Refresh Now" action:@selector(update) keyEquivalent:@"r"];
    refresh.target = self; [menu addItem:refresh];
    NSMenuItem *login = [[NSMenuItem alloc] initWithTitle:@"Launch at Login" action:@selector(toggleLogin:) keyEquivalent:@""];
    login.target = self; login.state = [self loginFileExists] ? NSControlStateValueOn : NSControlStateValueOff; [menu addItem:login];
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItem:[[NSMenuItem alloc] initWithTitle:@"Quit ChargeWatt" action:@selector(terminate:) keyEquivalent:@"q"]];
    self.statusItem.menu = menu;
    self.selectedMode = [[NSUserDefaults standardUserDefaults] stringForKey:@"PowerMode"] ?: @"hybrid";
    [self refreshModeMenu];
    [self update];
    [NSTimer scheduledTimerWithTimeInterval:2 target:self selector:@selector(update) userInfo:nil repeats:YES];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    if ([self helperInstalled] && ![self.selectedMode isEqualToString:@"hybrid"]) {
        [self runHelper:@"hybrid"];
    }
}

- (NSMenuItem *)modeItem:(NSString *)title mode:(NSString *)mode {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:@selector(selectMode:) keyEquivalent:@""];
    item.target = self; item.representedObject = mode; return item;
}

- (BOOL)helperInstalled {
    return [[NSFileManager defaultManager] isExecutableFileAtPath:@"/Library/PrivilegedHelperTools/com.codex.ChargeWattHelper"];
}

- (void)refreshModeMenu {
    self.hybridModeItem.state = [self.selectedMode isEqualToString:@"hybrid"] ? NSControlStateValueOn : NSControlStateValueOff;
    self.powerModeItem.state = [self.selectedMode isEqualToString:@"power"] ? NSControlStateValueOn : NSControlStateValueOff;
    self.batteryModeItem.state = [self.selectedMode isEqualToString:@"battery"] ? NSControlStateValueOn : NSControlStateValueOff;
    BOOL installed = [self helperInstalled];
    self.helperItem.title = installed ? @"Advanced Mode Helper Installed" : @"Install Advanced Mode Helper…";
    self.helperItem.enabled = YES;
    self.helperItem.action = installed ? nil : @selector(installHelper);
    self.helperItem.target = installed ? nil : self;
    self.powerModeItem.enabled = installed;
    self.batteryModeItem.enabled = installed;
}

- (NSString *)runHelper:(NSString *)mode {
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:@"/usr/bin/sudo"];
    task.arguments = @[@"-n", @"/Library/PrivilegedHelperTools/com.codex.ChargeWattHelper", mode];
    NSPipe *pipe = [NSPipe pipe]; task.standardOutput = pipe; task.standardError = pipe;
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) return error.localizedDescription;
    [task waitUntilExit];
    NSData *data = [pipe.fileHandleForReading readDataToEndOfFile];
    NSString *output = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"Unknown helper error";
    return task.terminationStatus == 0 ? nil : output;
}

- (void)selectMode:(NSMenuItem *)sender {
    NSString *mode = sender.representedObject;
    NSString *error = [self runHelper:mode];
    if (error) {
        NSAlert *alert = [NSAlert new]; alert.messageText = @"Could Not Change Power Mode"; alert.informativeText = error; [alert runModal];
        return;
    }
    self.selectedMode = mode;
    [[NSUserDefaults standardUserDefaults] setObject:mode forKey:@"PowerMode"];
    [self refreshModeMenu]; [self update];
}

- (void)installHelper {
    NSURL *installer = [[NSBundle mainBundle] URLForResource:@"Install ChargeWatt Helper" withExtension:@"command"];
    if (installer) [[NSWorkspace sharedWorkspace] openURL:installer];
}

- (NSDictionary *)batteryProperties {
    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"));
    if (!service) return nil;
    CFMutableDictionaryRef props = NULL;
    kern_return_t result = IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0);
    IOObjectRelease(service);
    return result == KERN_SUCCESS ? CFBridgingRelease(props) : nil;
}

- (void)setStatusText:(NSString *)text symbol:(NSString *)symbol color:(NSColor *)color {
    NSStatusBarButton *button = self.statusItem.button;
    NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:text];
    image = [image imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:13 weight:NSFontWeightSemibold]];
    image.template = YES;
    button.image = image;
    button.contentTintColor = color;
    NSDictionary *attributes = @{
        NSFontAttributeName: [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: NSColor.labelColor
    };
    NSString *displayText = self.latestPercentage > 0
        ? [NSString stringWithFormat:@"%ld%% · %@", (long)self.latestPercentage, text]
        : text;
    button.attributedTitle = [[NSAttributedString alloc] initWithString:[@" " stringByAppendingString:displayText] attributes:attributes];
}

- (NSString *)batterySymbolName {
    if (self.latestPercentage >= 88) return @"battery.100";
    if (self.latestPercentage >= 63) return @"battery.75";
    if (self.latestPercentage >= 38) return @"battery.50";
    if (self.latestPercentage >= 13) return @"battery.25";
    return @"battery.0";
}

- (void)update {
    NSDictionary *p = [self batteryProperties];
    if (!p) { [self setStatusText:@"—" symbol:@"exclamationmark.bolt.fill" color:NSColor.systemOrangeColor]; self.stateItem.title = @"Unable to read battery data"; return; }
    double voltage = [p[@"AppleRawBatteryVoltage"] doubleValue] ?: [p[@"Voltage"] doubleValue];
    NSNumber *currentNumber = p[@"InstantAmperage"] ?: p[@"Amperage"];
    int64_t signedCurrent = (int64_t)currentNumber.unsignedLongLongValue;
    double current = (double)signedCurrent;
    double batteryW = voltage * current / 1000000.0;
    BOOL charging = [p[@"IsCharging"] boolValue], connected = [p[@"ExternalConnected"] boolValue];
    NSInteger percent = [p[@"CurrentCapacity"] integerValue];
    self.latestPercentage = percent;
    if (charging || !connected) {
        [self stopWaitingAnimation];
        self.waitingDeadline = nil;
    }
    if (!self.hasPreviousConnection) {
        self.hasPreviousConnection = YES;
        self.previousConnected = connected;
    } else if (connected != self.previousConnected) {
        self.previousConnected = connected;
        [self animatePowerConnection:connected];
    }
    if ([self.selectedMode isEqualToString:@"battery"] && percent <= 20 && [self helperInstalled]) {
        if (![self runHelper:@"hybrid"]) {
            self.selectedMode = @"hybrid";
            [[NSUserDefaults standardUserDefaults] setObject:@"hybrid" forKey:@"PowerMode"];
            [self refreshModeMenu];
        }
    }
    if (!self.isAnimating) {
        if (charging) {
            [self setStatusText:[NSString stringWithFormat:@"%.1f W", MAX(0, batteryW)] symbol:@"bolt.fill" color:NSColor.systemGreenColor];
            self.stateItem.title = [NSString stringWithFormat:@"Charging · %ld%%", (long)percent];
        } else if (connected) {
            if ([self.selectedMode isEqualToString:@"power"]) {
                [self setStatusText:@"Power Supply" symbol:@"powerplug.fill" color:NSColor.systemOrangeColor];
                self.stateItem.title = [NSString stringWithFormat:@"Power Supply Only · %ld%%", (long)percent];
            } else if (self.waitingDeadline && [self.waitingDeadline timeIntervalSinceNow] > 0) {
                [self startWaitingAnimation];
            } else {
                [self setStatusText:@"Not Charging" symbol:@"bolt.slash.fill" color:NSColor.systemOrangeColor];
                self.stateItem.title = [NSString stringWithFormat:@"Connected to Power · Not Charging · %ld%%", (long)percent];
            }
        } else {
            [self setStatusText:[NSString stringWithFormat:@"%.1f W", fabs(batteryW)] symbol:[self batterySymbolName] color:NSColor.systemGreenColor];
            self.stateItem.title = [NSString stringWithFormat:@"On Battery · %ld%%", (long)percent];
        }
    }
    self.batteryItem.title = [NSString stringWithFormat:@"Battery %@ power: %.1f W", batteryW >= 0 ? @"charging" : @"discharge", fabs(batteryW)];
    NSDictionary *telemetry = p[@"PowerTelemetryData"];
    NSNumber *input = telemetry[@"SystemPowerIn"], *load = telemetry[@"SystemLoad"];
    NSNumber *rated = p[@"AdapterDetails"][@"Watts"];
    self.inputItem.title = input ? [NSString stringWithFormat:@"Adapter input: %.1f W%@", input.doubleValue / 1000.0, rated ? [NSString stringWithFormat:@" (rated %@ W)", rated] : @""] : @"Adapter input: —";
    self.loadItem.title = load ? [NSString stringWithFormat:@"System load: %.1f W", load.doubleValue / 1000.0] : @"System load: —";

    NSDictionary *batteryData = p[@"BatteryData"];
    NSNumber *fullCharge = p[@"AppleRawMaxCapacity"] ?: p[@"NominalChargeCapacity"] ?: batteryData[@"FccComp2"];
    NSNumber *designCapacity = p[@"DesignCapacity"] ?: batteryData[@"DesignCapacity"];
    NSNumber *cycles = p[@"CycleCount"] ?: batteryData[@"CycleCount"];
    NSNumber *designCycles = p[@"DesignCycleCount9C"];
    NSNumber *rawTemperature = p[@"Temperature"] ?: p[@"VirtualTemperature"];
    if (fullCharge.doubleValue > 0 && designCapacity.doubleValue > 0) {
        double health = fullCharge.doubleValue / designCapacity.doubleValue * 100.0;
        self.healthItem.title = [NSString stringWithFormat:@"Battery health: %.1f%%", health];
        self.capacityItem.title = [NSString stringWithFormat:@"Full charge capacity: %@ mAh", fullCharge];
        self.designItem.title = [NSString stringWithFormat:@"Design capacity: %@ mAh", designCapacity];
    } else {
        self.healthItem.title = @"Battery health: —";
        self.capacityItem.title = @"Full charge capacity: —";
        self.designItem.title = @"Design capacity: —";
    }
    self.cycleItem.title = cycles ? [NSString stringWithFormat:@"Cycle count: %@%@", cycles, designCycles ? [NSString stringWithFormat:@" / %@", designCycles] : @""] : @"Cycle count: —";
    if (rawTemperature.doubleValue > 0) {
        double celsius = rawTemperature.doubleValue / 10.0 - 273.15;
        double fahrenheit = celsius * 9.0 / 5.0 + 32.0;
        NSString *thermalState = celsius < 35.0 ? @"Normal" : (celsius < 40.0 ? @"Warm" : @"Hot");
        self.temperatureItem.title = [NSString stringWithFormat:@"Battery temperature: %.1f °C / %.1f °F · %@", celsius, fahrenheit, thermalState];
    } else {
        self.temperatureItem.title = @"Battery temperature: —";
    }
}

- (void)animatePowerConnection:(BOOL)connected {
    self.animationGeneration += 1;
    NSInteger generation = self.animationGeneration;
    self.isAnimating = YES;
    [self stopWaitingAnimation];
    self.waitingDeadline = connected ? [NSDate dateWithTimeIntervalSinceNow:20.0] : nil;
    NSArray<NSString *> *titles = connected
        ? @[@"Power Connected", @"Negotiating ·", @"Negotiating ··", @"Negotiating ···"]
        : @[@"Disconnecting…", @"Power Disconnected", @"Switching ·", @"Switching ··"];
    NSArray<NSString *> *symbols = connected
        ? @[@"powerplug.fill", @"bolt.horizontal.fill", @"bolt.horizontal.fill", @"bolt.horizontal.fill"]
        : @[@"powerplug.fill", @"powerplug", @"battery.100", @"battery.100"];
    NSArray<NSString *> *states = connected
        ? @[@"Power adapter detected", @"Negotiating power…", @"Negotiating power…", @"Waiting for charging…"]
        : @[@"Power adapter disconnected", @"Switching to battery…", @"Switching to battery…", @"On Battery"];

    for (NSInteger i = 0; i < titles.count; i++) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(i * 0.63 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (generation != self.animationGeneration) return;
            NSColor *color = connected ? NSColor.systemOrangeColor : (i < 2 ? NSColor.systemOrangeColor : NSColor.systemBlueColor);
            [self setStatusText:titles[i] symbol:symbols[i] color:color];
            self.stateItem.title = states[i];
        });
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(titles.count * 0.63 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (generation != self.animationGeneration) return;
        self.isAnimating = NO;
        [self update];
    });
}

- (void)startWaitingAnimation {
    if (self.waitingTimer) return;
    self.waitingFrame = 0;
    [self updateWaitingAnimation];
    self.waitingTimer = [NSTimer scheduledTimerWithTimeInterval:0.45 target:self selector:@selector(updateWaitingAnimation) userInfo:nil repeats:YES];
}

- (void)updateWaitingAnimation {
    if (!self.waitingDeadline || [self.waitingDeadline timeIntervalSinceNow] <= 0) {
        [self stopWaitingAnimation];
        self.waitingDeadline = nil;
        [self update];
        return;
    }
    NSArray<NSString *> *dots = @[@"·", @"··", @"···"];
    NSString *dot = dots[self.waitingFrame % dots.count];
    self.waitingFrame += 1;
    [self setStatusText:[NSString stringWithFormat:@"Waiting %@", dot] symbol:@"bolt.horizontal.fill" color:NSColor.systemOrangeColor];
    self.stateItem.title = [NSString stringWithFormat:@"Connected · Waiting for Charge %@ · %ld%%", dot, (long)self.latestPercentage];
}

- (void)stopWaitingAnimation {
    [self.waitingTimer invalidate];
    self.waitingTimer = nil;
}

- (NSURL *)loginURL { return [[[NSFileManager defaultManager] homeDirectoryForCurrentUser] URLByAppendingPathComponent:@"Library/LaunchAgents/com.codex.ChargeWatt.plist"]; }
- (BOOL)loginFileExists { return [[NSFileManager defaultManager] fileExistsAtPath:self.loginURL.path]; }
- (void)toggleLogin:(NSMenuItem *)sender {
    NSURL *url = self.loginURL;
    if ([self loginFileExists]) { [[NSFileManager defaultManager] removeItemAtURL:url error:nil]; sender.state = NSControlStateValueOff; return; }
    [[NSFileManager defaultManager] createDirectoryAtURL:url.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    NSDictionary *plist = @{@"Label": @"com.codex.ChargeWatt", @"ProgramArguments": @[[NSBundle mainBundle].executablePath], @"RunAtLoad": @YES, @"KeepAlive": @NO};
    if ([plist writeToURL:url error:nil]) sender.state = NSControlStateValueOn;
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        AppDelegate *delegate = [AppDelegate new];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
    }
    return 0;
}
