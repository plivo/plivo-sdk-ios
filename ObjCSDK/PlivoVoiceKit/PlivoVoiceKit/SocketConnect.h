//
//  SocketConnect.h
//  PlivoVoiceKit
//
//  Created by Venkata Sri Ram Karthik on 19/03/19.
//  Copyright © 2019 Plivo. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <SocketRocket/SocketRocket.h>

@interface SocketConnect : NSObject

@property (nonatomic, readonly) SRReadyState readyState;

- (void)openWebSocket:(NSMutableArray*)msg;
- (void)sendMessageWebSocket:(NSMutableArray*)msg;

@end
