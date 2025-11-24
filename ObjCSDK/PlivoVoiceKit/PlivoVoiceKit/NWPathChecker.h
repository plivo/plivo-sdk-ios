//
//  NWPathChecker.h
//  PlivoVoiceKit
//
//  Created by Karthik on 29/06/20.
//  Copyright © 2020 Plivo. All rights reserved.
//

#import <Foundation/Foundation.h>

extern NSString *const kReachabilityChangedNotification;


@interface NWPathChecker : NSObject

- (void)startNetworkMonitoring;

- (void)stopNetworkMonitoring;

@end
