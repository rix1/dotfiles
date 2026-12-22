// nightlight: Night Shift from the command line.
//
// Replaces smudge/nightlight (a third-party Homebrew tap) with the few
// commands in use. Night Shift has no public API; this talks to
// CBBlueLightClient in the private CoreBrightness framework, the same class
// System Settings uses, loaded at run time so nothing links against it.
//
// dotfiles-setup builds it into ~/.local/bin/nightlight:
//   clang -fobjc-arc -framework Foundation -o ~/.local/bin/nightlight nightlight.m

#import <Foundation/Foundation.h>
#include <dlfcn.h>

typedef struct { int hour; int minute; } NLTime;
typedef struct { NLTime from; NLTime to; } NLSchedule;
typedef struct {
    BOOL active;                 // Night Shift is in use (stays 1 with a schedule)
    BOOL enabled;                // warming the screen right now: "on"
    BOOL sunSchedulePermitted;   // Location Services allow sunset to sunrise
    int mode;                    // 0 no schedule, 1 sunset to sunrise, 2 custom times
    NLSchedule schedule;
    unsigned long long disableFlags;
    BOOL available;
} NLStatus;

@protocol NLBlueLightClient
- (BOOL)getBlueLightStatus:(NLStatus *)status;
- (BOOL)setEnabled:(BOOL)enabled;
- (BOOL)getStrength:(float *)strength;
- (BOOL)setStrength:(float)strength commit:(BOOL)commit;
- (BOOL)setMode:(int)mode;
- (BOOL)setSchedule:(NLSchedule *)schedule;
@end

static void usage(FILE *out) {
    fputs("usage: nightlight [command]\n"
          "  (no command)         status and warmth\n"
          "  status               whether Night Shift is on\n"
          "  on | off | toggle    switch it until the next scheduled change\n"
          "  temp                 show the warmth, 0-100\n"
          "  temp <0-100|3500K-6000K>, or just <0-100>\n"
          "                       set the warmth (does not switch it on or off)\n"
          "  schedule             show the schedule\n"
          "  schedule start       sunset to sunrise\n"
          "  schedule <from> <to> custom times, 24-hour HH:MM\n"
          "  schedule stop        no schedule\n", out);
}

static int die(NSString *msg) {
    fprintf(stderr, "nightlight: %s\n", msg.UTF8String);
    return 1;
}

static NSString *hhmm(NLTime t) { return [NSString stringWithFormat:@"%02d:%02d", t.hour, t.minute]; }

static BOOL parseTime(const char *s, NLTime *t) {
    int h, m; char extra;
    if (sscanf(s, "%d:%d%c", &h, &m, &extra) != 2 || h < 0 || h > 23 || m < 0 || m > 59) return NO;
    t->hour = h; t->minute = m;
    return YES;
}

// 0-100, or a colour temperature in kelvin: 6000K is no warming, 3500K is full.
static BOOL parseTemp(const char *s, float *strength) {
    char *end; long v = strtol(s, &end, 10);
    if (end == s) return NO;
    if ((*end == 'K' || *end == 'k') && end[1] == 0) {
        if (v < 3500 || v > 6000) return NO;
        *strength = (6000 - v) / 2500.0f;
        return YES;
    }
    if (*end != 0 || v < 0 || v > 100) return NO;
    *strength = v / 100.0f;
    return YES;
}

static NSString *statusLine(NLStatus st) {
    NSString *state = st.enabled ? @"on" : @"off";
    switch (st.mode) {
        case 1: return [NSString stringWithFormat:@"%@ until %@", state, st.enabled ? @"sunrise" : @"sunset"];
        case 2: return [NSString stringWithFormat:@"%@ until %@", state,
                        hhmm(st.enabled ? st.schedule.to : st.schedule.from)];
        default: return state;
    }
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (!dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY))
            return die(@"cannot load CoreBrightness");
        Class cls = NSClassFromString(@"CBBlueLightClient");
        if (!cls) return die(@"CBBlueLightClient is missing (did macOS change it?)");
        id<NLBlueLightClient> client = [[cls alloc] init];

        NLStatus st = {0};
        if (![client getBlueLightStatus:&st]) return die(@"cannot read the Night Shift status");
        if (!st.available) return die(@"Night Shift is not available on this Mac");

        NSString *cmd = argc > 1 ? @(argv[1]) : @"";
        float strength;

        if (argc == 1) {
            if (![client getStrength:&strength]) return die(@"cannot read the warmth");
            printf("%s, warmth %d\n", statusLine(st).UTF8String, (int)lroundf(strength * 100));
        } else if ([cmd isEqualToString:@"status"]) {
            puts(statusLine(st).UTF8String);
        } else if ([cmd isEqualToString:@"on"] || [cmd isEqualToString:@"off"] || [cmd isEqualToString:@"toggle"]) {
            BOOL want = [cmd isEqualToString:@"toggle"] ? !st.enabled : [cmd isEqualToString:@"on"];
            if (![client setEnabled:want]) return die(@"could not switch Night Shift");
            [client getBlueLightStatus:&st];
            puts(statusLine(st).UTF8String);
        } else if ([cmd isEqualToString:@"temp"] && argc == 2) {
            if (![client getStrength:&strength]) return die(@"cannot read the warmth");
            printf("%d\n", (int)lroundf(strength * 100));
        } else if ([cmd isEqualToString:@"temp"] || (argc == 2 && parseTemp(argv[1], &strength))) {
            const char *arg = [cmd isEqualToString:@"temp"] ? argv[2] : argv[1];
            if (!parseTemp(arg, &strength)) return die(@"warmth is 0-100 or 3500K-6000K");
            if (![client setStrength:strength commit:YES]) return die(@"could not set the warmth");
        } else if ([cmd isEqualToString:@"schedule"]) {
            if (argc == 2) {
                if (st.mode == 1) puts("sunset to sunrise");
                else if (st.mode == 2) printf("%s to %s\n", hhmm(st.schedule.from).UTF8String, hhmm(st.schedule.to).UTF8String);
                else puts("off");
            } else if (!strcmp(argv[2], "start")) {
                if (!st.sunSchedulePermitted) return die(@"sunset to sunrise needs Location Services for System Services");
                if (![client setMode:1]) return die(@"could not set the schedule");
            } else if (!strcmp(argv[2], "stop")) {
                if (![client setMode:0]) return die(@"could not stop the schedule");
            } else if (argc == 4) {
                NLSchedule s;
                if (!parseTime(argv[2], &s.from) || !parseTime(argv[3], &s.to)) return die(@"times are HH:MM, 24-hour");
                if (![client setSchedule:&s] || ![client setMode:2]) return die(@"could not set the schedule");
            } else {
                usage(stderr); return 2;
            }
        } else if ([cmd isEqualToString:@"help"] || [cmd isEqualToString:@"-h"] || [cmd isEqualToString:@"--help"]) {
            usage(stdout);
        } else {
            usage(stderr); return 2;
        }
    }
    return 0;
}
