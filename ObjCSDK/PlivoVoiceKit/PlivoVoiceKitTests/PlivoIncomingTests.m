//
//  PlivoIncomingTests.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoIncomingTests.h"

@implementation PlivoIncomingTests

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
    [PlivoEndpoint resetEndpoint];
    [super tearDown];
}

@end
