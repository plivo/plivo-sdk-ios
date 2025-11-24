//
//  PlivoOutgoingTests.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoOutgoingTests.h"

@implementation PlivoOutgoingTests

- (void)setUp
{
    [super setUp];
    
    endpoint = [[PlivoEndpoint alloc] init];
    endpoint.delegate = self;
    username = @"testusername";
    password = @"testpassword";
    
    [endpoint login:username AndPassword:password];
    
    _callbackInvoked = NO;
}

- (void)tearDown
{
    endpoint.delegate = nil;
    endpoint = nil;
    toURI = nil;
    [super tearDown];
}

/*
 Assuming the call is not answered till 2 seconds.
 */
- (void)testOutgoingCallRinging
{
    
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:5.0];
    toURI = @"sip:91xxxxxxxx@phone.plivo.com";
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    STAssertTrue(_callbackInvoked, @"Outgoing Ringing callback invoked");
    STAssertTrue(_callState == Ringing, @"Outgoing object state is ringing");
}

- (void)testOutgoingCallWithHeadersRinging
{
    
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:5.0];
    toURI = @"sip:91xxxxxxxx@phone.plivo.com";
    NSArray *keys = [NSArray arrayWithObjects:@"X-Ph-AdvisorID", nil];
    NSArray *objects = [NSArray arrayWithObjects:@"001", nil];
    
    NSDictionary *headers = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI headers:headers];
    
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    STAssertTrue(_callbackInvoked, @"Outgoing Ringing callback invoked");
    STAssertTrue(_callState == Ringing, @"Outgoing object state is ringing");
}

- (void)testOutgoingCallAnswered
{
    NSDate *fiveSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:5.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];

    toURI = @"sip:xxxxxxxxxxxxxxxxx@app.plivo.com";
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:fiveSecondsFromNow];
    STAssertTrue(_callbackInvoked, @"Outgoing Answered callback invoked");
    STAssertTrue(_callState == Ongoing, @"Outgoing object state is ongoing");
}

/*
 * Test case for outgoing call to an invalid number
 */
- (void)testOutgoinCallInvalid
{
    NSDate *threeSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:3.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];

    // The to number is invalid.
    toURI = @"sip:100000000000@phone.plivo.com";

    [outgoing call:toURI];

    [[NSRunLoop currentRunLoop] runUntilDate:threeSecondsFromNow];
    STAssertTrue(_callbackInvoked, @"Outgoing Invalid Number callback invoked");
    STAssertTrue(_callState == Terminated, @"Outgoing object state is terminated");
}

- (void)onOutgoingCallRinging:(PlivoOutgoing *)call
{
    _callbackInvoked = YES;
    _callState = call.state;
}

- (void)onOutgoingCallWithHeadersRinging:(PlivoOutgoing *)call
{
    _callbackInvoked = YES;
    _callState = call.state;
}

- (void)onOutgoingCallAnswered:(PlivoOutgoing *)call
{
    _callbackInvoked = YES;
    _callState = call.state;
}

- (void)onOutgoingCallInvalid:(PlivoOutgoing *)call
{
    _callbackInvoked = YES;
    _callState = call.state;
}

@end
