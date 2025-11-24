# plivo-ios-sdk
Version 2 of the IOS SDK with PushKit and CallKit support


### <a name="bullet2"></a>Steps to build SDK:

1. Clone the repo

2. ObjCSDK --> pjsip --> OpenSSL ---> build-libssl.sh

3. ObjCSDK --> pjsip --> build_pjsip.sh

4. ObjCSDK --> pjsip --> install_pjsip.sh


### <a name="bullet2"></a>To generate Binary:

1. ObjCSDK --> PlivoVoiceKit

2. Open PlivoVoiceKit.xcodeproj

3. XCode(IDE) --> Product --> Build

![plivo-iOSsdk-2.0](ReadMeImages/Xcode_Option.png)


4. Find Binary

![plivo-iOSsdk-2.0](ReadMeImages/FindBinary.png)

![plivo-iOSsdk-2.0](ReadMeImages/Binary_Location.png)

5. Open iOS SDK2 sample app 

[SDK Sample](https://github.com/SivaPlivo/IPv6_iOS)

6. Replace Binary

![plivo-iOSsdk-2.0](ReadMeImages/Replace.png)

### <a name="bullet2"></a>Deployment Steps:

a) GIT:
1. Change version in https://github.com/plivo/plivo-ios-sdk2/blob/develop/ObjCSDK/PlivoVoiceKit/PlivoVoiceKit/Info.plist and https://github.com/plivo/plivo-ios-sdk2/blob/develop/ObjCSDK/PlivoVoiceKit/PlivoVoiceKit/Constants.h in develop branch and commit it. 
2. Create existing production master tag if not there.
3. Merge changes from develop to master and create a new tag

b) Merge binaries:
1. Build SDK with iPhone XR and Generic IOS
2. `cd /Users/{UserName}/Library/Developer/Xcode/DerivedData/PlivoVoiceKit-{Hash}/Build/Products`
3. `lipo -create -output "PlivoVoiceKit" "Debug-iphonesimulator/PlivoVoiceKit.framework/PlivoVoiceKit" "Debug-iphoneos/PlivoVoiceKit.framework/PlivoVoiceKit"`
4. `cp -R Debug-iphoneos/PlivoVoiceKit.framework ./PlivoVoiceKit.framework`
5. `mv PlivoVoiceKit ./PlivoVoiceKit.framework/PlivoVoiceKit`

c) Install Cocoapods(Package Manager):
1. Install cocoapods using `brew install cocoapods`
2. Register using `pod trunk register {EMAIL} ‘{NAME}' --description='macbook air'`
3. Verify Email from cocoapods.

d) Deploy in S3 and Cocoapods:
1. Rename framework in s3 bucket https://s3-us-west-1.amazonaws.com/helpers.plivo.com/ios/plivo-ios-package-2.0.zip to plivo-ios-package-2.1.1.zip
2. Compress the zip file in /Users/{UserName}/Library/Developer/Xcode/DerivedData/PlivoVoiceKit-{Hash}/Build/Products and Upload new zip file to s3 bucket.
3. Check whether zip file from s3 bucket is getting downloaded or not.
4. Update the version in PlivoVoiceKit.podspec(Path: ~/Repo/PlivoVoiceKit.podspec)
5. Deploy into cocoapods using `pod spec lint PlivoVoiceKit.podspec` and `pod trunk push PlivoVoiceKit.podspec`.
6. Check for latest version in https://cocoapods.org/pods/PlivoVoiceKit.

e) Change framework in example app:
1. Checkout to develop and pull the latest changes.
2. Replace the framework in example app with the framework which is built.
3. Commit changes to develop branch and raise a pull request to master.
4. Merge pull request into master and run the app.
