//
//  PlivoOutgoing.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoOutgoing.h"
#import <pjsua-lib/pjsua.h>
#import "Constants.h"
#import "UtilClass.h"

extern pjsua_call_id getPjsuaCallId (pjsua_call_id pjsuaCallId, NSString *callId);

@implementation PlivoOutgoing {
    pjsua_acc_id acc_id;
    pjsua_call_id pjsuaCallId;
}

@synthesize accId;
- (void)setAccId:(int)accIdImpl {
    acc_id = accIdImpl;
}

@synthesize callId;

@synthesize muted;

@synthesize isOnHold;

@synthesize state;

- (id)init {
    self = [super init];
    muted = NO;
    isOnHold = NO;
    pjsuaCallId = -1;
    return self;
}

- (void)logDebug:(NSString *)msg
{
    [UtilClass logDebug:CLASSFILENAME message:msg];
}
/**
 * Fix call destination to format sip:number append kENDPOINTURL(Constants.h)
 */
NSString *fixSipUri(NSString *sipUri) {
    NSRange match;
    
    //trim whitespace
    NSString *trimmed=[sipUri stringByReplacingOccurrencesOfString:@" " withString:@""];
    
    //create mutable string
    NSMutableString *fixed = [NSMutableString stringWithString:trimmed];
    
    //search for 'sip:' in the head. Add it if not exist
    match = [fixed rangeOfString:@"sip:"];
    if (match.location == NSNotFound || match.location != 0) {
        [fixed insertString:@"sip:" atIndex:0];
    }
    
    //search for kENDPOINTURL(Constants.h) in the tail. Add it if not exist
    match = [fixed rangeOfString:kENDPOINTURL];
    if (match.location == NSNotFound) {
        [fixed appendString:kENDPOINTURL];
    }
    return fixed;
}

- (void)call:(NSString *)sipURI{
    if (sipURI.length == 0) {
        [self logDebug:[NSString stringWithFormat:@"Error initiating SIP call, Invalid URI %@", sipURI]];
        return;
    }
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    pj_status_t status;
    
    status = pjsua_verify_sip_url(dst_uri.ptr);
    if (status != PJ_SUCCESS)
    {
        [self logDebug:[NSString stringWithFormat:@"Invalid Callee URI %@", sipURI]];
        return;
    }
    state = Dialing;
    status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
    
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error initiating SIP call. (Error [%d])", status]];
        return;
    }
}

- (void)call:(NSString *)sipURI error:(NSError **)error{
    if (sipURI.length == 0) {
        [self logDebug:[NSString stringWithFormat:@"Error initiating SIP call, Invalid URI %@", sipURI]];
        if (error) {
            NSString *domain = @"com.plivo.PlivoVoiceKit";
            NSString *desc = [NSString stringWithFormat:@"Empty Callee URI"];
            NSDictionary *userInfo = @{ NSLocalizedDescriptionKey : desc };
            
            *error = [NSError errorWithDomain:domain
                                         code:298
                                     userInfo:userInfo];
        }
        return;
    }
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    pj_status_t status;
        
    status = pjsua_verify_sip_url(dst_uri.ptr);
    if (status != PJ_SUCCESS)
    {
        [self logDebug:[NSString stringWithFormat:@"Invalid Callee URI %@", sipURI]];
        if (error) {
            NSString *domain = @"com.plivo.PlivoVoiceKit";
            NSString *desc = [NSString stringWithFormat:@"Invalid Callee URI"];
            NSDictionary *userInfo = @{ NSLocalizedDescriptionKey : desc };
            *error = [NSError errorWithDomain:domain
                                         code:298
                                     userInfo:userInfo];
        }
        return;
    }
    state = Dialing;
    status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
        
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error initiating SIP call. (Error [%d])", status]];
        return;
    }
}

- (void)call:(NSString *)sipURI headers:(NSDictionary *)headers{
    if (sipURI.length == 0) {
        [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Invalid URI %@", sipURI]];
        return;
    }
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    pj_status_t status;
    
    status = pjsua_verify_sip_url(dst_uri.ptr);
    if (status != PJ_SUCCESS)
    {
        [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Invalid URI %@", sipURI]];
        return;
    }
    state = Dialing;
    int header_length = 0, i = 0;
    pjsua_msg_data msg_data;
    pjsua_msg_data_init(&msg_data);
    
    // Custom Headers
    NSArray* keys = [headers allKeys];
    header_length = (int)[keys count];
    if (header_length == 0) {
        [self logDebug:@"Error in call with Headers: No Headers found"];
        status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: (Error [%d])", status]];
            return;
        }
    } else {
        char *head;
        char *tail;
        NSCharacterSet *set = [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_+()"] invertedSet];
        
        pj_str_t head_pj;
        pj_str_t tail_pj;
        
        pjsip_generic_string_hdr CustomHeader[header_length];
        
        for (NSString* key in keys) {
            
            id value = [headers objectForKey:key];
            if(([key rangeOfCharacterFromSet:set].location != NSNotFound) ||
               ([value rangeOfCharacterFromSet:set].location != NSNotFound)) {
                [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: %s:%s contains characters that aren't allowed", [key UTF8String], [value UTF8String]]];
                continue;
            }
            
            if (([[key uppercaseString] hasPrefix:@"X-PH"]) &&
                ([key length] <= 24) &&
                ([value length] <= 48)) {
                head = (char*)[key UTF8String];
                tail = (char*)[value UTF8String];
                
                head_pj = pj_str(head);
                tail_pj = pj_str(tail);
                
                pjsip_generic_string_hdr_init2(&CustomHeader[i], &head_pj, &tail_pj);
                pj_list_push_back(&msg_data.hdr_list, &CustomHeader[i++]);
            } else {
                [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Skipping %@:%@", key, value]];
            }
        }
        status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, &msg_data, &pjsuaCallId);
        
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: (Error [%d])", status]];
            return;
        }
    }
}

- (void)call:(NSString *)sipURI headers:(NSDictionary *)headers error:(NSError **)error{
    if (sipURI.length == 0) {
        [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Invalid URI %@", sipURI]];
        if (error) {
            NSString *domain = @"com.plivo.PlivoVoiceKit";
            NSString *desc = [NSString stringWithFormat:@"Empty Callee URI"];
            NSDictionary *userInfo = @{ NSLocalizedDescriptionKey : desc };
            
            *error = [NSError errorWithDomain:domain
                                         code:298
                                     userInfo:userInfo];
        }
        return;
    }
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    pj_status_t status;
        
    status = pjsua_verify_sip_url(dst_uri.ptr);
    if (status != PJ_SUCCESS)
    {
        [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Invalid URI %@", sipURI]];
        if (error) {
            NSString *domain = @"com.plivo.PlivoVoiceKit";
            NSString *desc = [NSString stringWithFormat:@"Invalid Callee URI"];
            NSDictionary *userInfo = @{ NSLocalizedDescriptionKey : desc };
            
            *error = [NSError errorWithDomain:domain
                                         code:298
                                     userInfo:userInfo];
        }
        return;
    }
    state = Dialing;
    int header_length = 0, i = 0;
    pjsua_msg_data msg_data;
    pjsua_msg_data_init(&msg_data);
        
    // Custom Headers
    NSArray* keys = [headers allKeys];
    header_length = (int)[keys count];
    if (header_length == 0) {
        [self logDebug:@"Error in call with Headers: No Headers found"];
        status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: (Error [%d])", status]];
            return;
        }
    } else {
        char *head;
        char *tail;
        NSCharacterSet *set = [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_+()"] invertedSet];
        
        pj_str_t head_pj;
        pj_str_t tail_pj;
        
        pjsip_generic_string_hdr CustomHeader[header_length];
        
        for (NSString* key in keys) {
            
            id value = [headers objectForKey:key];
            if(([key rangeOfCharacterFromSet:set].location != NSNotFound) ||
               ([value rangeOfCharacterFromSet:set].location != NSNotFound)) {
                [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: %s:%s contains characters that aren't allowed", [key UTF8String], [value UTF8String]]];
                continue;
            }
            
            if (([[key uppercaseString] hasPrefix:@"X-PH"]) &&
                ([key length] <= 24) &&
                ([value length] <= 48)) {
                head = (char*)[key UTF8String];
                tail = (char*)[value UTF8String];
                
                head_pj = pj_str(head);
                tail_pj = pj_str(tail);
                
                pjsip_generic_string_hdr_init2(&CustomHeader[i], &head_pj, &tail_pj);
                pj_list_push_back(&msg_data.hdr_list, &CustomHeader[i++]);
            } else {
                [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: Skipping %@:%@", key, value]];
            }
        }
        status = pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, &msg_data, &pjsuaCallId);
        
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Error in call with Headers: (Error [%d])", status]];
            return;
        }
    }
}

- (void)sendDigits:(NSString *)digits {
    if (isOnHold) {
        [self logDebug:@"Error in sending digits: call is onhold"];
        return;
    }
    if (state != Ongoing) {
        [self logDebug:@"Error in sending digits: there is no active call now"];
        return;
    }
    if (digits.length > 24) {
        [self logDebug:@"Error in sending digits: digits length cannot be more than 24"];
        return;
    }

    char *dtmf = (char*)[digits UTF8String];
    pj_str_t dtmfDigits = pj_str(dtmf);
    pj_status_t status = pjsua_call_dial_dtmf(pjsuaCallId, &dtmfDigits);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in sending digits: dial dtmf failed, error code is [%d]", status]];
    }
}

- (void)disconnect {
    pjsua_call_info info;

    state = Terminated;

    if (pjsuaCallId < 0) { //invalid ID, result from failed call
        [self logDebug:@"Error in disconnecting call: invalid call id"];
        return;
    }
    pj_status_t status = pjsua_call_get_info(pjsuaCallId, &info);
    if (status != PJ_SUCCESS) {//check if call is exist
        [self logDebug:[NSString stringWithFormat:@"Error in disconnecting call: call info could not be fetched: error code %d", status]];
        return;
    }
    status = pjsua_call_hangup(pjsuaCallId, 0, NULL, NULL);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in disconnecting call: call could not be disconnected: error code %d", status]];
        return;
    }

    //set it to -1, so we know that it is invalid ID.
    pjsuaCallId = -1;
}

- (void)hangup {
    pjsua_call_info info;
    
    if (pjsuaCallId < 0) { //invalid ID, result from failed call
        [self logDebug:@"Error in hangup call: invalid call id"];
        return;
    }
    pj_status_t status = pjsua_call_get_info(pjsuaCallId, &info);
    if (status != PJ_SUCCESS) {//check if call is exist
        [self logDebug:[NSString stringWithFormat:@"Error in hangup call: call info could not be fetched: error code %d", status]];
        return;
    }
    state = Terminated;
    status = pjsua_call_hangup(pjsuaCallId, 0, NULL, NULL);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in hangup call: hangup could not be completed: error code %d", status]];
    }
}

- (void)mute {
    if (muted) {
        [self logDebug:@"Error in muting call: call is already on mute"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsuaCallId, &call_info);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in muting call: call info could not be fetched, error code is [%d]", status]];
        return;
    }
    status = pjsua_conf_disconnect(0, call_info.conf_slot);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in muting call: error code is [%d]", status]];
        return;
    }
    muted = YES;
}

- (void)unmute {
    if (!muted) {
        [self logDebug:@"Error in unmuting call: call is not on mute"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsuaCallId, &call_info);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unmuting call: call info could not be fetched, error code is [%d]", status]];
        return;
    }
    status = pjsua_conf_connect(0, call_info.conf_slot);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unmuting call: call could not be connected, error code is [%d]", status]];
        return;
    }
    muted = NO;
}

- (void) hold{
    if (isOnHold) {
        [self logDebug:@"Error in holding call: call is already on hold"];
        return;
    }
    if (state != Ongoing) {
        [self logDebug:@"Error in holding call: call is not active"];
        return;
    }
    pjsuaCallId = getPjsuaCallId(pjsuaCallId, callId);
    if (pjsuaCallId == -1) {
        [self logDebug:@"Error in holding call: call id is invalid"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsuaCallId, &call_info);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in holding call: call info could not be fetched, error code is [%d]", status]];
        return;
    }
    if (call_info.conf_slot == PJSUA_INVALID_ID) {
        [self logDebug:@"Error in holding call: invalid conference port"];
        return;
    }
    status = pjsua_conf_disconnect(0, call_info.conf_slot);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in holding call: call could not be disconnected, error code is [%d]", status]];
        return;
    }
    status = pjsua_set_null_snd_dev();
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in holding call: sound device release failure, error code is [%d]", status]];
        return;
    }
    isOnHold = YES;
}

- (void) unhold{
    if (!isOnHold) {
        [self logDebug:@"Error in unholding call: call is not on hold"];
        return;
    }
    if (state != Ongoing) {
        [self logDebug:@"Error in unholding call: call is not active"];
        return;
    }
    //Wait for 5 secs for interrupting app to release audio devices.
    //[NSThread sleepForTimeInterval:5.0];
    pjsuaCallId = getPjsuaCallId(pjsuaCallId, callId);
    if (pjsuaCallId == -1) {
        [self logDebug:@"Error in unholding call: call id is invalid"];
        return;
    }
    int capture_dev = 0, playback_dev = 0;
    pj_status_t status = pjsua_get_snd_dev(capture_dev, playback_dev);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unholding call: getting sound device failed, error code is [%d]", status]];
    }
    status = pjsua_set_snd_dev(capture_dev, playback_dev);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unholding call: setting sound device failed, error code is [%d]", status]];
    }
    pjsua_call_info call_info;
    
    status = pjsua_call_get_info(pjsuaCallId, &call_info);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unholding call: call info could not be fetched, error code is [%d]", status]];
    }
    status = pjsua_conf_connect(0, call_info.conf_slot);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in unholding call: call could not be reconnected: error code is [%d]", status]];
        return;
    }
    isOnHold = NO;
}

@end

