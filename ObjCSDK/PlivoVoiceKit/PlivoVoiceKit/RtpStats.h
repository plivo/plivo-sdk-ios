//
//  RtpStats.h
//  PlivoVoiceKit
//
//  Created by Venkata Sri Ram Karthik on 25/03/19.
//  Copyright © 2019 Plivo. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface RtpStats : NSObject

- (id)init;
+ (NSMutableDictionary *) getInitialStats:(BOOL)isCallAnswered;
+ (NSDictionary*) getLocalStats:(pjsua_stream_stat)streamStats :(pjsua_stream_info)streamInfo :(float)audioLevel;
+ (NSDictionary*) getRemoteStats:(pjsua_stream_stat)streamStats :(pjsua_stream_info)streamInfo :(float)audioLevel;
+ (NSString*) getNetworkType:(SEGReachability *)curReach;

@end
