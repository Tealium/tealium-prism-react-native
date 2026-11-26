require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "TealiumPrismReactNativeContextApi"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => min_ios_version_supported }
  s.source       = { :git => "https://github.com/Tealium/tealium-prism-react-native.git", :tag => "#{s.version}" }

  s.source_files = "ios/Sources/**/*.{h,m,mm,swift}"
  s.private_header_files = "ios/Sources/**/*.h"

  install_modules_dependencies(s)
  # The ContextAPI subspec's ObjC `+load` loader (ContextAPIAutomaticLoader) registers the
  # Context API module factory with every Tealium instance at launch — no app code required.
  s.dependency "tealium-prism/ContextAPI", "~> 0.8"
  # The core bridge's public helpers (withInstance, subscribe, PromiseRejection, ErrorCode). The
  # npm peerDependency on @tealium/prism-react-native pins the version.
  s.dependency "TealiumPrismReactNative"
end
