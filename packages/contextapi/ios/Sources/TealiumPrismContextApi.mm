#import "TealiumPrismContextApi.h"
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
                                                         completion:^(NSString * _Nullable result, TealiumPrismContextApiRejection * _Nullable rejection) {
        if (rejection) {
            reject(rejection.code, rejection.message, rejection.error);
        } else {
            resolve(result);
        }
    }];
}

@end
