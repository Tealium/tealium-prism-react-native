#import "TealiumPrismContextApi.h"
// Core's generated Swift header declares `PromiseRejection`, which the completion below receives.
// Same framework/static-library split as this package's own Swift header.
#if __has_include(<TealiumPrismReactNative/TealiumPrismReactNative-Swift.h>)
#import <TealiumPrismReactNative/TealiumPrismReactNative-Swift.h>
#else
#import "TealiumPrismReactNative-Swift.h"
#endif
// Framework builds (`use_frameworks!`) only expose the generated Swift header
// under the module path; static library builds expose it by bare name.
#if __has_include(<TealiumPrismReactNativeContextApi/TealiumPrismReactNativeContextApi-Swift.h>)
#import <TealiumPrismReactNativeContextApi/TealiumPrismReactNativeContextApi-Swift.h>
#else
#import "TealiumPrismReactNativeContextApi-Swift.h"
#endif

@implementation TealiumPrismContextApi

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
    return std::make_shared<facebook::react::NativeTealiumPrismContextApiSpecJSI>(params);
}

+ (NSString *)moduleName
{
  return @"TealiumPrismContextApi";
}

- (void)fetchEngineResponse:(NSString *)instanceId
                   engineId:(NSString *)engineId
                    resolve:(RCTPromiseResolveBlock)resolve
                     reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismContextApiBridge fetchEngineResponseWithInstanceId:instanceId
                                                           engineId:engineId
                                                         completion:^(NSString * _Nullable result, PromiseRejection * _Nullable rejection) {
        if (rejection) {
            reject(rejection.code, rejection.message, rejection.error);
        } else {
            resolve(result);
        }
    }];
}

@end
