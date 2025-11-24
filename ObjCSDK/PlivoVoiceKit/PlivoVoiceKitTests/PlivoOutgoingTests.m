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
    
    endpoint = [[PlivoEndpoint alloc] initWithDebug:true];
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
    [PlivoEndpoint resetEndpoint];
    [super tearDown];
}

/*
 Assuming the call is not answered till 2 seconds.
 */
- (void)testOutgoingCallRinging
{
    
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    toURI = @"sip:91xxxxxxxx@phone.plivo.com";
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Ringing callback invoked");
    XCTAssertTrue(_callState == Ringing, @"Outgoing object state is ringing");
}

- (void)testOutgoingCallWithHeadersRinging
{
    
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    toURI = @"sip:91xxxxxxxx@phone.plivo.com";
    NSArray *keys = [NSArray arrayWithObjects:@"X-Ph-AdvisorID", nil];
    NSArray *objects = [NSArray arrayWithObjects:@"001", nil];
    
    NSDictionary *headers = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI headers:headers];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Ringing callback invoked");
    XCTAssertTrue(_callState == Ringing, @"Outgoing object state is ringing");
}

- (void)testOutgoingCallInvalidURI
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    toURI = @"sispd:xxxxxxxxxxxxxxxxx@phbone.plivo.com";
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Ringing callback invoked");
    XCTAssertFalse(_callState == Ringing, @"Outgoing object state is ringing");
}
- (void)testOutgoingCallWithHeadersFailed
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    toURI = @"sip:x@phonxe.plivo.com";
    NSArray *keys = [NSArray arrayWithObjects:@"X-Ph-AdvisorID", nil];
    NSArray *objects = [NSArray arrayWithObjects:@"001", nil];
    
    NSDictionary *headers = [NSDictionary dictionaryWithObjects:objects forKeys:keys];
    
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    [outgoing call:toURI headers:headers];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Ringing callback invoked");
    XCTAssertFalse(_callState == Ringing, @"Outgoing object state is ringing");
}

- (void)testOutgoinCallError
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    // The to number is invalid.
    toURI = @"sippppp:plivo31s80928080721@ppppp";
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Invalid Number callback invoked");
    XCTAssertFalse(_callState == Terminated, @"Outgoing object state is terminated");
}
- (void)testOutgoinCallBlank
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    // The to number is invalid.
    toURI = @"";
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Invalid Number callback invoked");
    XCTAssertFalse(_callState == Terminated, @"Outgoing object state is terminated");
}

- (void)testOutgoingCallAnswered
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];

    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing call:toURI];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Answered callback invoked");
    XCTAssertTrue(_callState == Ongoing, @"Outgoing object state is ongoing");
}

/*
 * Test case for outgoing call to an invalid number
 */
- (void)testOutgoinCallInvalid
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];

    // The to number is invalid.
    toURI = @"sip:plivoplivo234180830125630@phone.plivo.com";

    [outgoing call:toURI];

    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Invalid Number callback invoked");
    XCTAssertTrue(_callState == Terminated, @"Outgoing object state is terminated");
}

- (void) testDisconnect {
    
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    // The to number is invalid.
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing disconnect];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Call hangup should not be invoked");
    XCTAssertFalse(_callState == Terminated, @"Outgoing call hangup should not be called");
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    [outgoing disconnect];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Call hangup callback invoked");
    XCTAssertTrue(_callState == Terminated, @"Outgoing call hangup should be called");
}

- (void) testUnmute {
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    [outgoing mute];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    
    [outgoing unmute];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    XCTAssertTrue(outgoing.muted == false, @"Outgoing unmute should work");
    
}
- (void) testMute {
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    [outgoing mute];
    XCTAssertTrue(outgoing.muted == true, @"Outgoing mute should work");
}
- (void)testHangup {
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing hangup];
    XCTAssertFalse(_callbackInvoked, @"Outgoing Call hangup should not be invoked");
    XCTAssertFalse(_callState == Terminated, @"Outgoing call hangup should not be called");
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    [outgoing hangup];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    XCTAssertTrue(_callbackInvoked, @"Outgoing Call hangup callback invoked");
    XCTAssertTrue(_callState == Terminated, @"Outgoing call hangup should be called");
    
}
- (void)testHold
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    [outgoing hold];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    XCTAssertTrue(outgoing.isOnHold == true, @"Outgoing call is onhold");
}
- (void)testUnhold
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    PlivoOutgoing *outgoing = [endpoint createOutgoingCall];
    
    toURI = @"sip:xxxxxxxxxxxxxxxxx@phone.plivo.com";
    
    [outgoing call:toURI];
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    [outgoing hold];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    
    [outgoing unhold];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3.0]];
    XCTAssertTrue(outgoing.isOnHold == false, @"Outgoing call is not onhold");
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

- (void)onOutgoingCallHangup:(PlivoOutgoing *)call
{
    _callbackInvoked = YES;
    _callState = call.state;
}

@end
