//
//  UtilClass.h
//  PlivoVoiceKit
//
//  Created by Siva  on 20/06/17.
//  Copyright © 2017 Plivo. All rights reserved.
//

#ifndef SDKCOMMON_H_
#define SDKCOMMON_H_

#define ERRBUF_SIZE 64

#import <Foundation/Foundation.h>
#import "pjsip.h"


@interface UtilClass : NSObject
{
    @public
        char errbuf[ERRBUF_SIZE];
}

+ (NSMutableArray *) consoleLog ;

// Type conversion functions

/* Function for converting from pj_str_t type to NSString type */
+ (NSString *)PJStringToNSString:(const pj_str_t *)pjString;

/* Function for converting from NSString type to pj_str_t type */
+ (pj_str_t)NSStringtoPJString:(NSString *)nsString;

/* Function for creates pj_str_t from NSString prefixed with "sip:" */
+ (pj_str_t)appendSiptoPJStr:(NSString *)pjString;

+ (BOOL)isNetworkAvailable;

+ (void)logDebug:(NSString *)name message:(NSString *)msg;

+ (void)setDebugFlag:(BOOL)isDebug;

+ (void)setAnswerFlag:(BOOL)didTry;

+ (BOOL)getAnswerFlag;

+ (void)setRejectFlag:(BOOL)didTry;

+ (BOOL)getRejectFlag;

+ (void)setInviteFlag:(BOOL)didTry;

+ (BOOL)getInviteFlag;

+ (NSError *)errorWithMessage:(NSString *)msg code:(int)code;

+ (NSNumber*) getCurrentTimeInMilliSeconds;

+ (NSString*) convertDictToJSON:(NSMutableDictionary *)dict;

@end

#endif
