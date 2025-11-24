//
//  SocketConnectTests.m
//  PlivoVoiceKitTests
//
//  Created by Venkata Sri Ram Karthik on 04/04/19.
//  Copyright © 2019 Plivo. All rights reserved.
//

#import "SocketConnectTests.h"

@implementation SocketConnectTests

- (void)setUp
{
    [super setUp];
    
    socketConnect = [[SocketConnect alloc] init];
    _socketOpened = NO;
}

- (void)tearDown
{
    [super tearDown];
}

- (void)testWebSocketOpen
{
    NSDate *tenSecondsFromNow = [NSDate dateWithTimeIntervalSinceNow:10.0];
    
    [socketConnect openWebSocket];
    
    [[NSRunLoop currentRunLoop] runUntilDate:tenSecondsFromNow];
    
    XCTAssertTrue(socketConnect.readyState == 1, @"Delegate should send -registerSuccess");
}


@end
