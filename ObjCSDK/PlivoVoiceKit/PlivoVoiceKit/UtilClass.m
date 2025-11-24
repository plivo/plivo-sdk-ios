//
//  UtilClass.m
//  PlivoVoiceKit
//
//  Created by Siva  on 20/06/17.
//  Copyright © 2017 Plivo. All rights reserved.
//

#import "UtilClass.h"
#import <SystemConfiguration/SCNetworkReachability.h>
#include "Constants.h"

static BOOL DEBUGFLAG = NO;
static BOOL ANSWERBEFORECALLID = NO;
static BOOL REJECTBEFORECALLID = NO;
static BOOL INVITEBEFORECALLID = NO;

@implementation UtilClass
+ (NSMutableArray *) consoleLog {
    static NSMutableArray *initial = nil;
    if (initial==nil){
        initial = [NSMutableArray array];
    }
    return initial;
}

/* Function for converting from pj_str_t type to NSString type */
+ (NSString *)PJStringToNSString:(const pj_str_t *)pjString
{
    NSString *result = [NSString alloc];
    result = [result initWithBytesNoCopy:pjString->ptr
                                  length:pjString->slen
                                encoding:NSASCIIStringEncoding
                            freeWhenDone:NO];
    
    return result;
}

/* Function for converting from NSString type to pj_str_t type */
+ (pj_str_t)NSStringtoPJString:(NSString *)nsString
{
    const char *cStr = [nsString cStringUsingEncoding:NSASCIIStringEncoding];
    
    pj_str_t result;
    pj_cstr(&result, cStr);
    return result;
}

/* Function for creates pj_str_t from NSString prefixed with "sip:" */
+ (pj_str_t)appendSiptoPJStr:(NSString *)string {
    return [self NSStringtoPJString:[@"sip:" stringByAppendingString:string]];
}

/********************************************************************************
 ** Function Name       : isNetworkAvailable
 ** Description         : Checks if the networks is reachable
 ** Input Parameters    : none
 ** Output Parameters   : none
 ** Return Values       : none
 ********************************************************************************/

+ (BOOL)isNetworkAvailable
{
//    CFNetDiagnosticRef diag;
//    diag = CFNetDiagnosticCreateWithURL (NULL, (__bridge CFURLRef)[NSURL URLWithString:@"www.apple.com"]);
//    
//    CFNetDiagnosticStatus status;
//    status = CFNetDiagnosticCopyNetworkStatusPassively(diag, NULL);
//    
//    CFRelease (diag);
//    
//    if (status == kCFNetDiagnosticConnectionUp) {
//        return TRUE;
//    } else {
//        return FALSE;
//    }
    
    SCNetworkReachabilityFlags flags;
    SCNetworkReachabilityRef address;
    address = SCNetworkReachabilityCreateWithName(NULL,"www.google.com" );
    Boolean success = SCNetworkReachabilityGetFlags(address, &flags);
    CFRelease(address);
    
    bool canReach = success
    && !(flags & kSCNetworkReachabilityFlagsConnectionRequired)
    && (flags & kSCNetworkReachabilityFlagsReachable);
    
    return canReach;
}

+ (void)setDebugFlag:(BOOL)isDebug {
    DEBUGFLAG = isDebug;
}

+ (void)setAnswerFlag:(BOOL)didTry {
    ANSWERBEFORECALLID = didTry;
}

+ (BOOL)getAnswerFlag {
    return ANSWERBEFORECALLID;
}

+ (void)setRejectFlag:(BOOL)didTry {
    REJECTBEFORECALLID = didTry;
}

+ (BOOL)getRejectFlag {
    return REJECTBEFORECALLID;
}

+ (void)setInviteFlag:(BOOL)didTry {
    INVITEBEFORECALLID = didTry;
}

+ (BOOL)getInviteFlag {
    return INVITEBEFORECALLID;
}
    
+ (void)logDebug:(NSString *)name message:(NSString *)msg {
    NSDate *today = [NSDate date];
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"HH:mm:ss.SSS"];
    NSString *currentTime = [dateFormatter stringFromDate:today];
    if (DEBUGFLAG) {
        NSLog(@"%@    %@  %@", currentTime, name, msg);
    }
    if ([UtilClass.consoleLog count]>900){
        [UtilClass.consoleLog removeObjectAtIndex:0];
    }
    [UtilClass.consoleLog addObject:[NSString stringWithFormat:@"%@    %@  %@", currentTime, name, msg]];
}

+ (NSError *) errorWithMessage:(NSString *)msg code:(int)code{
    NSDictionary *userInfo = @{ NSLocalizedDescriptionKey : msg };
    NSError *error = [NSError errorWithDomain:ERRORDOMAIN
                                         code:code
                                     userInfo:userInfo];
    return error;
}

+ (NSNumber*) getCurrentTimeInMilliSeconds {
    NSTimeInterval time = ([[NSDate date] timeIntervalSince1970]);
    long digits = (long)time;
    int decimalDigits = (int)(fmod(time, 1) * 1000);
    long timestamp = (digits * 1000) + decimalDigits;
    return [NSNumber numberWithLong:timestamp];
}

+ (NSString*) convertDictToJSON:(NSMutableDictionary *)dict {
    NSError *error = nil;
    NSData *json;
    if ([NSJSONSerialization isValidJSONObject:dict])
    {
        json = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:&error];
        if (json != nil && error == nil)
        {
            NSString *jsonString = [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding];
            return jsonString;
        }
    } else {
        NSLog(@"JSON conversion cannot be done for Dict:%@", dict);
    }
    return @"";
}

@end
