//
//  PlivoOutgoing.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoOutgoing.h"
#import <pjsua-lib/pjsua.h>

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

@synthesize state;

- (id)init {
    self = [super init];
    muted = NO;
    pjsuaCallId = -1;
    return self;
}

/**
 * Fix call destination to format sip:number@phone.plivo.com
 */
NSString *fixSipUri(NSString *sipUri) {
    NSRange match;
    
    //trim whitespace
    NSString *trimmed = [sipUri stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    
    //create mutable string
    NSMutableString *fixed = [NSMutableString stringWithString:trimmed];
    
    //search for 'sip:' in the head. Add it if not exist
    match = [fixed rangeOfString:@"sip:"];
    if (match.location == NSNotFound || match.location != 0) {
        [fixed insertString:@"sip:" atIndex:0];
    }
    
    //search for '@phone.plivo.com' in the tail. Add it if not exist
    match = [fixed rangeOfString:@"@phone.plivo.com"];
    if (match.location == NSNotFound) {
        [fixed appendString:@"@phone.plivo.com"];
    }
    return fixed;
}

- (void)call:(NSString *)sipURI {
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    state = Dialing;
    pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
}

- (void)call:(NSString *)sipURI headers:(NSDictionary *)headers {
    NSString *sipUriFixed = fixSipUri(sipURI);
    char *sip_uri = (char*)[sipUriFixed UTF8String];
    pj_str_t dst_uri = pj_str(sip_uri);
    state = Dialing;
    int header_length = 0, i = 0;

    pjsua_msg_data msg_data;
    pjsua_msg_data_init(&msg_data);
    
    // Custom Headers
    NSArray* keys = [headers allKeys];
    header_length = [keys count];

    if (header_length) {
        char *head;
        char *tail;
        NSCharacterSet *set = [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-"] invertedSet];
        
        pj_str_t head_pj;
        pj_str_t tail_pj;
    
        pjsip_generic_string_hdr CustomHeader[header_length];
    
        for (NSString* key in keys) {
        
            id value = [headers objectForKey:key];
            if(([key rangeOfCharacterFromSet:set].location != NSNotFound) ||
               ([value rangeOfCharacterFromSet:set].location != NSNotFound)) {
                NSLog(@"%s:%s contains characters that aren't allowed", [key UTF8String], [value UTF8String]);
                continue;
            }
            
            if (([key hasPrefix:@"X-PH"] || [key hasPrefix:@"X-Ph"]) &&
                ([key length] <= 24) &&
                ([value length] <= 48)) {

                head = (char*)[key UTF8String];
                tail = (char*)[value UTF8String];
        
                head_pj = pj_str(head);
                tail_pj = pj_str(tail);
        
                pjsip_generic_string_hdr_init2(&CustomHeader[i], &head_pj, &tail_pj);
                pj_list_push_back(&msg_data.hdr_list, &CustomHeader[i++]);
            } else {
                NSLog(@"Skipping %@:%@", key, value);
            }
        }
        pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, &msg_data, &pjsuaCallId);
    } else {
        pjsua_call_make_call(acc_id, &dst_uri, 0, NULL, NULL, &pjsuaCallId);
    }
}

- (void)sendDigits:(NSString *)digits {
    char *dtmf = (char*)[digits UTF8String];
    pj_str_t dtmfDigits = pj_str(dtmf);
    pjsua_call_dial_dtmf(pjsuaCallId, &dtmfDigits);
}

- (void)disconnect {
    pjsua_call_info info;

    state = Terminated;

    if (pjsuaCallId < 0) { //invalid ID, result from failed call
        return;
    }
    if (pjsua_call_get_info(pjsuaCallId, &info) == PJ_SUCCESS) {//check if call is exist
        pjsua_call_hangup(pjsuaCallId, 0, NULL, NULL);
    }

    //set it to -1, so we know that it is invalid ID.
    pjsuaCallId = -1;
}

- (void)hangup {
    state = Terminated;
    pjsua_call_hangup(pjsuaCallId, 0, NULL, NULL);
}

- (void)mute {
    if (!muted) {
        pjsua_call_info call_info;
        pjsua_call_get_info(pjsuaCallId, &call_info);
        if (call_info.conf_slot != PJSUA_INVALID_ID) {
            pjsua_conf_disconnect(0, call_info.conf_slot);
            muted = YES;
        }
    }
}

- (void)unmute {
    if (muted) {
        pjsua_call_info call_info;
        pjsua_call_get_info(pjsuaCallId, &call_info);
        pjsua_conf_connect(0, call_info.conf_slot);
        muted = NO;
    }
}

- (void) hold{
	pjsuaCallId = getPjsuaCallId(pjsuaCallId, callId);
	pjsua_call_info call_info;
	pjsua_call_get_info(pjsuaCallId, &call_info);
	if (call_info.conf_slot != PJSUA_INVALID_ID) {
		pjsua_conf_disconnect(0, call_info.conf_slot);
	}
	int snd_status = -1;
	snd_status = pjsua_set_no_snd_dev();
}

- (void) unhold{
	//Wait for 5 secs for interrupting app to release audio devices.
	[NSThread sleepForTimeInterval:5.0];
	pjsuaCallId = getPjsuaCallId(pjsuaCallId, callId);
	int capture_dev = 0, playback_dev = 0, snd_status = -1;
	pjsua_get_snd_dev(capture_dev, playback_dev);
	snd_status = pjsua_set_snd_dev(capture_dev, playback_dev);
	pjsua_call_info call_info;
	pjsua_call_get_info(pjsuaCallId, &call_info);
	pjsua_conf_connect(0, call_info.conf_slot);
}

@end

