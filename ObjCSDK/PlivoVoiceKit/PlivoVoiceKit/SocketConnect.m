//
//  SocketConnect.m
//  PlivoVoiceKit
//
//  Created by Venkata Sri Ram Karthik on 19/03/19.
//  Copyright © 2019 Plivo. All rights reserved.
//

#import "SocketConnect.h"
#import "Constants.h"
#import "UtilClass.h"

@interface SocketConnect() <SRWebSocketDelegate>
@end

@implementation SocketConnect {
    SRWebSocket *webSocket;
    NSMutableArray *statsMessage;
}


- (void)logDebug:(NSString *)msg
{
    [UtilClass logDebug:CLASSFILENAME message:msg];
}

#pragma mark - Connection

- (void)openWebSocket:(NSMutableArray*)messageArray {
    webSocket.delegate = nil;
    webSocket = nil;
    NSString *urlString = STATSSOCKET_URL;
    webSocket = [[SRWebSocket alloc] initWithURL:[NSURL URLWithString:urlString]];
    webSocket.delegate = self;
    [self logDebug:@"Opening Websocket"];
    [webSocket open];
    _readyState = webSocket.readyState;
    statsMessage = messageArray;
}

- (void)sendMessageWebSocket:(NSMutableArray*)messageArray
{
    for (NSString *eachMessage in messageArray) {
        [self logDebug:[NSString stringWithFormat:@"Sending iOS Stats: %@", eachMessage]];
        [webSocket send:eachMessage];
    }
    [messageArray removeAllObjects];
}

#pragma mark - SRWebSocket delegate

- (void)webSocketDidOpen:(SRWebSocket *)webSocket;
{
    _readyState = webSocket.readyState;
    [self logDebug:@"Websocket Connected"];
    [self sendMessageWebSocket:statsMessage];
}

- (void)webSocket:(SRWebSocket *)webSocket didReceiveMessage:(id)message {
    [self logDebug:[NSString stringWithFormat:@"Websocket Received: %@", message]];
}

- (void)webSocket:(SRWebSocket *)webSocket didFailWithError:(NSError *)error {
    _readyState = webSocket.readyState;
    [self logDebug:[NSString stringWithFormat:@"Websocket Failed with Error: %@", error]];
}

- (void)webSocket:(SRWebSocket *)webSocket didCloseWithCode:(NSInteger)code reason:(nullable NSString *)reason wasClean:(BOOL)wasClean {
    _readyState = webSocket.readyState;
    [self logDebug:[NSString stringWithFormat:@"Websocket closing with code %ld reason %@", (long)code, reason]];
}

- (void)webSocket:(SRWebSocket *)webSocket didReceivePong:(NSData *)pongPayload;
{
    [self logDebug:@"Websocket received pong"];
}

- (void)webSocket:(SRWebSocket *)webSocket didReceiveMessageWithString:(nonnull NSString *)string
{
    [self logDebug:[NSString stringWithFormat:@"Received from server:\"%@\"", string]];
}

@end
