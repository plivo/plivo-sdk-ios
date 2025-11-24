#!/usr/bash

# Copy armv7 binary
cp /Users/tsudot/Library/Developer/Xcode/DerivedData/PlivoEndpoint-ceqfwbznxbvbopcstaeblwfsidub/Build/Products/Debug-iphoneos/libPlivoEndpoint.a armv7/ 
# Copy i386 binary
cp /Users/tsudot/Library/Developer/Xcode/DerivedData/PlivoEndpoint-ceqfwbznxbvbopcstaeblwfsidub/Build/Products/Debug-iphonesimulator/libPlivoEndpoint.a i386/

# Generate a universal binary
xcrun -sdk iphoneos lipo i386/libPlivoEndpoint.a armv7/libPlivoEndpoint.a -create -output libPlivoEndpoint.a


echo "Copying static file and header files to plivo-ios-sdk repo.\n"

cp libPlivoEndpoint.a /Users/tsudot/workspace/plivo-ios-sdk/libPlivoEndpoint.a
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoCall.h /Users/tsudot/workspace/plivo-ios-sdk/Headers/PlivoCall.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoEndpoint.h /Users/tsudot/workspace/plivo-ios-sdk/Headers/PlivoEndpoint.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoIncoming.h /Users/tsudot/workspace/plivo-ios-sdk/Headers/PlivoIncoming.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoOutgoing.h /Users/tsudot/workspace/plivo-ios-sdk/Headers/PlivoOutgoing.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoRest.h /Users/tsudot/workspace/plivo-ios-sdk/Headers/PlivoRest.h

echo "Copying static file and header files to plivo-ios-package folder.\n"

cp libPlivoEndpoint.a /Users/tsudot/workspace/plivo-ios-package/libPlivoEndpoint.a
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoCall.h /Users/tsudot/workspace/plivo-ios-package/Headers/PlivoCall.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoEndpoint.h /Users/tsudot/workspace/plivo-ios-package/Headers/PlivoEndpoint.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoIncoming.h /Users/tsudot/workspace/plivo-ios-package/Headers/PlivoIncoming.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoOutgoing.h /Users/tsudot/workspace/plivo-ios-package/Headers/PlivoOutgoing.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoRest.h /Users/tsudot/workspace/plivo-ios-package/Headers/PlivoRest.h

echo "Copying static file and header files to plivo-ios-examples folder.\n"

cp libPlivoEndpoint.a /Users/tsudot/workspace/plivo-ios-examples/libPlivoEndpoint.a
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoCall.h /Users/tsudot/workspace/plivo-ios-examples/Headers/PlivoCall.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoEndpoint.h /Users/tsudot/workspace/plivo-ios-examples/Headers/PlivoEndpoint.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoIncoming.h /Users/tsudot/workspace/plivo-ios-examples/Headers/PlivoIncoming.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoOutgoing.h /Users/tsudot/workspace/plivo-ios-examples/Headers/PlivoOutgoing.h
cp /Users/tsudot/workspace/plivo-ios-sdk/PlivoEndpoint/PlivoEndpoint/PlivoRest.h /Users/tsudot/workspace/plivo-ios-examples/Headers/PlivoRest.h

