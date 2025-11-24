//
//  PlivoEndpointTests.m
//  PlivoEndpointTests
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoEndpointTests.h"

@implementation PlivoEndpointTests

- (void)setUp
{
    [super setUp];

    endpoint = [[PlivoEndpoint alloc] initWithDebug:true];
    endpoint.delegate = self;
    _callbackInvoked = NO;
}

- (void)tearDown
{
    endpoint.delegate = nil;
    endpoint = nil;
    [PlivoEndpoint resetEndpoint];
    [super tearDown];
}

- (void) testInit {
    endpoint = nil;
    [PlivoEndpoint resetEndpoint];
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    endpoint = [[PlivoEndpoint alloc] init];
    XCTAssertFalse(endpoint == nil, @"Endpoint should initialise");
}

- (void)testRegistrationSuccess
{
    username = @"testusername";
    password = @"testpassword";
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    
    [endpoint login:username AndPassword:password];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    XCTAssertTrue(_callbackInvoked, @"Delegate should send -registerSuccess");
}

- (void)testRegisterFailure
{
    // Assuming this username/password combo doesn't exist in the system
    username = @"testwrongusername";
    password = @"testwrongpassword";
    
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    
    [endpoint login:username AndPassword:password];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    XCTAssertTrue(_callbackInvoked, @"Delegate should send -registerFailure");
}

- (void)testCreateOutgoingCall
{
    // Check if accId is the same
    username = @"testusername";
    password = @"testpassword";
    
    [endpoint login:username AndPassword:password];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    XCTAssertTrue(endpoint.accId == outgoing.accId, @"Outgoing object contains the parent account ID");
}

- (void)onLogin
{
    _callbackInvoked = YES;
}

- (void)onLoginFailed
{
    _callbackInvoked = YES;
}

@end
