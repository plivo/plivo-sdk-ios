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

    endpoint = [[PlivoEndpoint alloc] init];
    endpoint.delegate = self;
    _callbackInvoked = NO;
}

- (void)tearDown
{
    endpoint.delegate = nil;
    endpoint = nil;
    [super tearDown];
}

- (void)testRegistrationSuccess
{
    username = @"testusername";
    password = @"testpassword";
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:5.0];
    
    [endpoint login:username AndPassword:password];
    
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    
    STAssertTrue(_callbackInvoked, @"Delegate should send -registerSuccess");
}

- (void)testRegisterFailure
{
    // Assuming this username/password combo doesn't exist in the system
    username = @"testwrongusername";
    password = @"testwrongpassword";
    
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:5.0];
    
    [endpoint login:username AndPassword:password];
    
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    
    STAssertTrue(_callbackInvoked, @"Delegate should send -registerFailure");
}

- (void)testCreateOutgoingCall
{
    // Check if accId is the same
    username = @"testusername";
    password = @"testpassword";
    
    [endpoint login:username AndPassword:password];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    STAssertTrue(endpoint.accId == outgoing.accId, @"Outgoing object contains the parent account ID");
}

- (void)testCreateOutgoingCallWithHeaders
{
    // Check if accId is the same
    username = @"testusername";
    password = @"testpassword";
    NSArray *keys = [NSArray arrayWithObjects:@"X-PH-AdvisorID", @"X-Ph-AdvisorName",
                     @"X-PH-ExcessLength", @"Advisor", @"X-PH-A-Very-Long-Name-For-The-Header-Check", nil];
    NSArray *objects = [NSArray arrayWithObjects:@"001", @"blah",
                        @"thisisareallylongstringwhichwillbeskippedwhenparsingforcustomheadersforsip", @"001", @"LongName", nil];
    NSDictionary *dictionary = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    [endpoint login:username AndPassword:password AndHeaders:dictionary];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    STAssertTrue(endpoint.accId == outgoing.accId, @"Outgoing object contains the parent account ID");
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
