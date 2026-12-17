#import "TealiumPrismReactNative.h"
// Framework builds (`use_frameworks!`) only expose the generated Swift header
// under the module path; static library builds expose it by bare name.
#if __has_include(<TealiumPrismReactNative/TealiumPrismReactNative-Swift.h>)
#import <TealiumPrismReactNative/TealiumPrismReactNative-Swift.h>
#else
#import "TealiumPrismReactNative-Swift.h"
#endif

@implementation TealiumPrismReactNative

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
    return std::make_shared<facebook::react::NativeTealiumPrismReactNativeSpecJSI>(params);
}

+ (NSString *)moduleName
{
  return @"TealiumPrismReactNative";
}

#pragma mark - Core

- (void)getSdkVersion:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
    resolve(TealiumPrismVersion.sdkVersion);
}

- (void)echoJsonValue:(NSString *)input
              resolve:(RCTPromiseResolveBlock)resolve
               reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge echoJsonValue:input
                              resolve:resolve
                               reject:reject];
}

- (NSString *)create:(NSString *)account
             profile:(NSString *)profile
         environment:(NSString *)environment
        settingsFile:(NSString * _Nullable)settingsFile
         settingsUrl:(NSString * _Nullable)settingsUrl
            logLevel:(NSString * _Nullable)logLevel
{
    return [TealiumPrismBridge createInstanceWithAccount:account
                                                profile:profile
                                            environment:environment
                                           settingsFile:settingsFile
                                            settingsUrl:settingsUrl
                                               logLevel:logLevel];
}

- (void)track:(NSString *)instanceId
         name:(NSString *)name
         type:(NSString *)type
     dataJson:(NSString * _Nullable)dataJson
      resolve:(RCTPromiseResolveBlock)resolve
       reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge trackWithInstanceId:instanceId
                                       name:name
                                       type:type
                                   dataJson:dataJson
                                    resolve:resolve
                                     reject:reject];
}

- (void)flushEventQueue:(NSString *)instanceId
                resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge flushEventQueueWithInstanceId:instanceId
                                              resolve:resolve
                                               reject:reject];
}

- (void)shutdown:(NSString *)instanceId
         resolve:(RCTPromiseResolveBlock)resolve
          reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge shutdownWithInstanceId:instanceId
                                       resolve:resolve
                                        reject:reject];
}

#pragma mark - Trace

- (void)joinTrace:(NSString *)instanceId
               id:(NSString *)traceId
          resolve:(RCTPromiseResolveBlock)resolve
           reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge joinTraceWithInstanceId:instanceId
                                             id:traceId
                                        resolve:resolve
                                         reject:reject];
}

- (void)leaveTrace:(NSString *)instanceId
           resolve:(RCTPromiseResolveBlock)resolve
            reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge leaveTraceWithInstanceId:instanceId
                                         resolve:resolve
                                          reject:reject];
}

- (void)forceEndOfVisit:(NSString *)instanceId
                resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge forceEndOfVisitWithInstanceId:instanceId
                                              resolve:resolve
                                               reject:reject];
}

#pragma mark - Visitor ID

- (void)getVisitorId:(NSString *)instanceId
              resolve:(RCTPromiseResolveBlock)resolve
               reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge getVisitorIdWithInstanceId:instanceId
                                            resolve:resolve
                                             reject:reject];
}

- (void)regenerateVisitorId:(NSString *)instanceId
                     resolve:(RCTPromiseResolveBlock)resolve
                      reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge regenerateVisitorIdWithInstanceId:instanceId
                                                   resolve:resolve
                                                    reject:reject];
}

- (void)eraseVisitorIdLocalHistory:(NSString *)instanceId
                            resolve:(RCTPromiseResolveBlock)resolve
                             reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge eraseVisitorIdLocalHistoryWithInstanceId:instanceId
                                                          resolve:resolve
                                                           reject:reject];
}

#pragma mark - DataLayer

// `expiryEncoded` is optional on the JS side. Codegen represents a nullable `number`
// param as a boxed `NSNumber *` without a `_Nullable` annotation (unlike nullable
// strings), so the generated protocol declares it nonnull even though RN still forwards
// nil for a JS `null`. These signatures have to match the generated protocol exactly;
// the Swift bridge takes the parameter as `NSNumber?` and reads nil as "no expiry".

- (void)dataLayerPutAll:(NSString *)instanceId
                dataJson:(NSString *)dataJson
           expiryEncoded:(NSNumber *)expiryEncoded
                 resolve:(RCTPromiseResolveBlock)resolve
                  reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerPutAllWithInstanceId:instanceId
                                             dataJson:dataJson
                                        expiryEncoded:expiryEncoded
                                              resolve:resolve
                                               reject:reject];
}

- (void)dataLayerPutValue:(NSString *)instanceId
                      key:(NSString *)key
                valueJson:(NSString *)valueJson
            expiryEncoded:(NSNumber *)expiryEncoded
                  resolve:(RCTPromiseResolveBlock)resolve
                   reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerPutValueWithInstanceId:instanceId
                                                   key:key
                                             valueJson:valueJson
                                         expiryEncoded:expiryEncoded
                                               resolve:resolve
                                                reject:reject];
}

- (void)dataLayerGet:(NSString *)instanceId
                 key:(NSString *)key
             resolve:(RCTPromiseResolveBlock)resolve
              reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerGetWithInstanceId:instanceId
                                              key:key
                                          resolve:resolve
                                           reject:reject];
}

- (void)dataLayerGetAll:(NSString *)instanceId
                resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerGetAllWithInstanceId:instanceId
                                             resolve:resolve
                                              reject:reject];
}

- (void)dataLayerRemove:(NSString *)instanceId
                   keys:(NSArray *)keys
                resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerRemoveWithInstanceId:instanceId
                                                 keys:keys
                                              resolve:resolve
                                               reject:reject];
}

- (void)dataLayerClear:(NSString *)instanceId
               resolve:(RCTPromiseResolveBlock)resolve
                reject:(RCTPromiseRejectBlock)reject
{
    [TealiumPrismBridge dataLayerClearWithInstanceId:instanceId
                                            resolve:resolve
                                             reject:reject];
}

@end
