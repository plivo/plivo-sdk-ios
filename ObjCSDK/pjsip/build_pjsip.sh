#!/bin/sh

#  build_pjsip.sh
#  Script to build pjsip for plivo-ios-sdk
#  This script build for these architectures:
#   - armv7
#   - armv7s
#   - arm64
#   - i386 (simulator)
#   - x86_64 (simulator)
#
#  Copyright (c) 2013 Plivo Inc. All rights reserved.

#TODO: Read for input after every arch compilation
# Check if the library exists in the individual folder.
CWD=`pwd`

# cat showdate.sh
#!/bin/bash
#echo "Date is: `date`"
#
## cat mainscript.sh
##!/bin/bash
#echo "You are login as: `whoami`"
#echo "`/bin/sh $CWD/OpenSSL/build-libssl.sh`" # exact path for the script file


PJPROJECT_FILE_NAME="pjproject-2.7.2.tar.bz2"
PJPROJECT_SRC_DIR="pjproject-2.7.2"

#PJPROJECT_FILE_NAME="pjproject-trunk.tar.bz2"
#PJPROJECT_SRC_DIR="pjproject-trunk"

CONFIG_SITE_H="$PJPROJECT_SRC_DIR/pjlib/include/pj/config_site.h"
PATCH_LOG_H="$PJPROJECT_SRC_DIR/pjlib/include/pj/log.h"

TAR="/usr/bin/tar xvjf"
RM="/bin/rm"
TOUCH="/usr/bin/touch"
CD="/usr/bin/cd"
library_list="libg7221codec-arm-apple-darwin_ios.a libgsmcodec-arm-apple-darwin_ios.a \
              libpj-arm-apple-darwin_ios.a libpjlib-util-arm-apple-darwin_ios.a \
              libpjmedia-arm-apple-darwin_ios.a libpjmedia-audiodev-arm-apple-darwin_ios.a libpjmedia-codec-arm-apple-darwin_ios.a \
              libpjnath-arm-apple-darwin_ios.a libpjsip-arm-apple-darwin_ios.a \
              libpjsip-simple-arm-apple-darwin_ios.a libpjsip-ua-arm-apple-darwin_ios.a libpjsua-arm-apple-darwin_ios.a \
              libresample-arm-apple-darwin_ios.a libspeex-arm-apple-darwin_ios.a libpjsdp-arm-apple-darwin_ios.a libsrtp-arm-apple-darwin_ios.a \
              libpjmedia-videodev-arm-apple-darwin_ios.a libilbccodec-arm-apple-darwin_ios.a"

#copy our config_site.h
copy_config_site_h()
{
    echo "Copy $CONFIG_SITE_H"
    cp -v config_site.h $CONFIG_SITE_H
    ##apply_log_patch
}

apply_log_patch()
{
    echo "Copy $PATCH_LOG_H"
    cp -v log.h $PATCH_LOG_H
}

prep_pjsip_source()
{
    echo "Untar $PJPROJECT_FILE_NAME"
    $TAR $PJPROJECT_FILE_NAME
    #$RM $PJPROJECT_FILE_NAME
}

build_pjsip_armv7()
{
    rm -rf $CWD/$PJPROJECT_SRC_DIR
    prep_pjsip_source
    copy_config_site_h
    
    export CC=`xcrun -find -sdk iphoneos clang`
    echo "Building armv7 libs..."
    cd ./$PJPROJECT_SRC_DIR
    ARCH='-arch armv7' CFLAGS="-DNDEBUG -fembed-bitcode" ./configure-iphone --prefix=$CWD/armv7 --with-ssl=$CWD/OpenSSL/bin/iPhoneOS12.2-armv7.sdk --with-opus=$CWD/Opus/build/built/iPhoneOS12.2-armv7.sdk
    make dep && make clean && make && make install
    cp pjmedia/lib/libpjsdp-armv7-apple-darwin_ios.a $CWD/armv7/lib
    cd $CWD
}

build_pjsip_armv7s()
{

    rm -rf $CWD/$PJPROJECT_SRC_DIR
    prep_pjsip_source
    copy_config_site_h
    
    export CC=`xcrun -find -sdk iphoneos clang`
    echo "Building armv7s libs..."
    cd ./$PJPROJECT_SRC_DIR
    ARCH='-arch armv7s' CFLAGS="-DNDEBUG -fembed-bitcode" ./configure-iphone --prefix=$CWD/armv7s --with-ssl=$CWD/OpenSSL/bin/iPhoneOS12.2-armv7s.sdk --with-opus=$CWD/Opus/build/built/iPhoneOS12.2-armv7s.sdk
    make dep && make clean && make && make install
    cp pjmedia/lib/libpjsdp-armv7s-apple-darwin_ios.a $CWD/armv7s/lib
    cd $CWD
}


build_pjsip_arm64()
{
    rm -rf $CWD/$PJPROJECT_SRC_DIR
    prep_pjsip_source
    copy_config_site_h
    
    export CC=`xcrun -find -sdk iphoneos clang`
    echo "Building arm64 libs..."
    cd ./$PJPROJECT_SRC_DIR
    ARCH='-arch arm64' CFLAGS="-DNDEBUG -fembed-bitcode" ./configure-iphone  --prefix=$CWD/arm64 --with-ssl=$CWD/OpenSSL/bin/iPhoneOS12.2-arm64.sdk --with-opus=$CWD/Opus/build/built/iPhoneOS12.2-arm64.sdk
    make -j dep && make clean && make -j && make install
    cp pjmedia/lib/libpjsdp-arm64-apple-darwin_ios.a $CWD/arm64/lib
    cd $CWD
}


build_pjsip_i386()
{
    rm -rf $CWD/$PJPROJECT_SRC_DIR
    prep_pjsip_source
    copy_config_site_h
    
    echo "Building i386 libs for simulator.."
    cd ./$PJPROJECT_SRC_DIR
    #export CC=`xcrun -find -sdk iphoneos clang`
    #export CC=/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/usr/bin/gcc
    export DEVPATH=/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer
    ARCH="-arch i386" CFLAGS="-O2 -DNDEBUG -m32 -miphoneos-version-min=8.0 -fembed-bitcode" LDFLAGS="-O2 -m32 -miphoneos-version-min=8.0 -fembed-bitcode" ./configure-iphone --prefix=$CWD/i386 --with-ssl=$CWD/OpenSSL/bin/iPhoneSimulator12.2-i386.sdk --with-opus=$CWD/Opus/build/built/iPhoneSimulator12.2-i386.sdk
    make dep && make clean && make && make install
    cp pjmedia/lib/libpjsdp-i386-apple-darwin_ios.a $CWD/i386/lib
    cd $CWD
}

build_pjsip_x86_64()
{
    rm -rf $CWD/$PJPROJECT_SRC_DIR
    prep_pjsip_source
    copy_config_site_h

    echo "Building x86_64 libs for simulator.."
    cd ./$PJPROJECT_SRC_DIR
    export CC=`xcrun -find -sdk iphoneos clang`
    export DEVPATH=/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer
    ARCH="-arch x86_64" CFLAGS="-O2 -DNDEBUG -m32 -miphoneos-version-min=8.0 -fembed-bitcode" LDFLAGS="-O2 -m32 -miphoneos-version-min=8.0 -fembed-bitcode" ./configure-iphone --prefix=$CWD/x86_64 --with-ssl=$CWD/OpenSSL/bin/iPhoneSimulator12.2-x86_64.sdk --with-opus=$CWD/Opus/build/built/iPhoneSimulator12.2-x86_64.sdk
    make dep && make clean && make && make install
    cp pjmedia/lib/libpjsdp-x86_64-apple-darwin_ios.a $CWD/x86_64/lib
    cd $CWD
}

copy_headers()
{
    mkdir -p Include
    mkdir Include/pjlib
    mkdir Include/pjlib-util
    mkdir Include/pjmedia
    mkdir Include/pjnath
    mkdir Include/pjsip

    cp -av $PJPROJECT_SRC_DIR/pjlib/include Include/pjlib/
    cp -av $PJPROJECT_SRC_DIR/pjlib-util/include Include/pjlib-util/
    cp -av $PJPROJECT_SRC_DIR/pjmedia/include Include/pjmedia/
    cp -av $PJPROJECT_SRC_DIR/pjnath/include Include/pjnath/
    cp -av $PJPROJECT_SRC_DIR/pjsip/include Include/pjsip/
}

create_fat_lib()
{
    mkdir -p Library
    echo "Creating Library..."
    for file in $library_list
    do
        echo ">>> $file"
        #/usr/bin/xcrun -sdk iphoneos lipo -arch armv7 armv7/lib/$file -arch armv7s armv7s/lib/$file -arch i386 i386/lib/$file -create -output Library/$file
        # /usr/bin/xcrun -sdk iphoneos lipo -arch arm64 arm64/lib/${file//arm/arm64} -create -output Library/$file
        /usr/bin/xcrun -sdk iphoneos lipo -arch arm64 arm64/lib/${file//arm/arm64} -arch armv7 armv7/lib/${file//arm/armv7} -arch armv7s armv7s/lib/${file//arm/armv7s} -arch x86_64 x86_64/lib/${file//arm/x86_64} -arch i386 i386/lib/${file//arm/i386} -create -output Library/$file
    done
}

cleanup()
{
    echo "Cleaning Up..."
    rm -rf $CWD/arm64
    rm -rf $CWD/armv7s
    rm -rf $CWD/armv7
    rm -rf $CWD/i386
    rm -rf $CWD/x86_64
    rm -rf $CWD/$PJPROJECT_SRC_DIR
}

init()
{
    echo "Initialising..."
    rm -rf $CWD/Include && mkdir -p Include
    rm -rf $CWD/Library && mkdir -p Library
}

echo "PJSIP library builder"

init

prep_pjsip_source
copy_config_site_h

build_pjsip_armv7
build_pjsip_armv7s
build_pjsip_arm64
build_pjsip_i386
build_pjsip_x86_64

copy_headers
create_fat_lib

cleanup
