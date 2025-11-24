##
# build scripts to merge libPlivoEndpoint.a for simulator and device into one lib file
BUILD_MODE=Release # Set to Debug/Release
EXAMPLE_DIR=/Users/tsudot/workspace/plivo-ios-examples

mkdir -p simulator
mkdir -p device

cp -v /Users/tsudot/Library/Developer/Xcode/DerivedData/PlivoEndpoint-ceqfwbznxbvbopcstaeblwfsidub/Build/Products/$BUILD_MODE-iphonesimulator/libPlivoEndpoint.a simulator/
cp -v /Users/tsudot/Library/Developer/Xcode/DerivedData/PlivoEndpoint-ceqfwbznxbvbopcstaeblwfsidub/Build/Products/$BUILD_MODE-iphoneos/libPlivoEndpoint.a device/

xcrun -sdk iphoneos lipo simulator/libPlivoEndpoint.a device/libPlivoEndpoint.a -create -output libPlivoEndpoint.a

cp libPlivoEndpoint.a $EXAMPLE_DIR/PlivoLogin/
cp libPlivoEndpoint.a $EXAMPLE_DIR/PlivoIncomingApp/
cp libPlivoEndpoint.a $EXAMPLE_DIR/PlivoOutgoingApp/
cp libPlivoEndpoint.a ../libPlivoEndpoint.a

echo "Copied binary to example folders."

cp -R ../PlivoEndpoint/PlivoEndpoint/*.h $EXAMPLE_DIR/PlivoLogin/Headers/
cp -R ../PlivoEndpoint/PlivoEndpoint/*.h $EXAMPLE_DIR/PlivoIncomingApp/Headers/
cp -R ../PlivoEndpoint/PlivoEndpoint/*.h $EXAMPLE_DIR/PlivoOutgoingApp/Headers/

echo "Copied headers to example folders."

cp -R ../PlivoEndpoint/PlivoEndpoint/*.h ../Headers

echo "Copied headers to ios-sdk-folder."

rm -rf device simulator
