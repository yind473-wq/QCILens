#import "TelephonyReader.h"
#import <TargetConditionals.h>
#import <dlfcn.h>
#import <dispatch/dispatch.h>

// Undocumented, read-only CoreTelephony selector. No entitlement bypass.
@protocol QLConnectionReader <NSObject>
- (id)getInternetConnectionStateSync:(NSError **)error;
@end

@implementation TelephonyReader
+ (NSDictionary<NSString *, NSString *> *)readSnapshot {
#if TARGET_OS_SIMULATOR
    return @{@"error": @"Simulator has no cellular modem."};
#else
    @try {
        static void *framework;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            framework = dlopen("/System/Library/Frameworks/CoreTelephony.framework/CoreTelephony", RTLD_LAZY | RTLD_LOCAL);
        });
        if (!framework) return @{@"error": @"CoreTelephony unavailable."};
        Class cls = NSClassFromString(@"CoreTelephonyClient");
        if (!cls) return @{@"error": @"CoreTelephonyClient unavailable."};
        id<QLConnectionReader> client = [[cls alloc] init];
        if (![client respondsToSelector:@selector(getInternetConnectionStateSync:)])
            return @{@"error": @"Connection state selector unavailable."};
        NSError *error = nil;
        id status = [client getInternetConnectionStateSync:&error];
        if (error) return @{@"error": [NSString stringWithFormat:@"%@ (%ld)", error.domain, (long)error.code]};
        if (!status) return @{@"error": @"No connection state returned."};
        return @{@"raw": [status description] ?: @""};
    } @catch (NSException *exception) {
        return @{@"error": exception.name ?: @"CoreTelephony exception"};
    }
#endif
}
@end
