#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface TelephonyReader : NSObject
+ (NSDictionary<NSString *, NSString *> *)readSnapshot;
@end
NS_ASSUME_NONNULL_END
