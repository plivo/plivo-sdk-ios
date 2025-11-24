//
//  PlivoEndpointTests.h
//  PlivoEndpointTests
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import <SenTestingKit/SenTestingKit.h>
#import "PlivoEndpoint.h"

@interface PlivoEndpointTests : SenTestCase <PlivoEndpointDelegate> {
    PlivoEndpoint *endpoint;
    NSString *username;
    NSString *password;
    BOOL _callbackInvoked;
}

@end
