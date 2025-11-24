//
//  PlivoOutgoingTests.h
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import <XCTest/XCtest.h>
#import "PlivoEndpoint.h"

@interface PlivoOutgoingTests : XCTestCase <PlivoEndpointDelegate>
{
    PlivoEndpoint *endpoint;
    NSString *username;
    NSString *password;
    NSString *toURI;
    BOOL _callbackInvoked;
    PlivoCallState _callState;
}
@end
