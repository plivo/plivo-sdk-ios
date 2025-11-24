//
//  PlivoIncoming.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoIncoming.h"
#import <pjsua-lib/pjsua.h>

extern NSString *pjstrToNSStr(pj_str_t str);
extern pjsua_call_id getPjsuaCallId (pjsua_call_id pjsuaCallId, NSString *callId);

@implementation PlivoIncoming {
    pjsua_acc_id acc_id;
    pjsua_conf_port_id conf_slot;
    pjsua_call_id pjsipCallId;
}

@synthesize accId;
- (void)setAccId:(int)accIdImpl {
    acc_id = accIdImpl;
}

@synthesize callId;

@synthesize fromContact;
@synthesize toContact;
@synthesize muted;
@synthesize state;


- (id)init {
    self = [super init];
    muted = NO;
    pjsipCallId = -1;
    return self;
}

- (void)answer {
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    // Answer the call
    pjsua_call_info call_info;
    pjsua_call_get_info(pjsipCallId, &call_info);
    state = Ongoing;
    pjsua_call_answer(pjsipCallId, 200, NULL, NULL);
}

- (void)sendDigits:(NSString *)digits {
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    char *dtmf = (char*)[digits UTF8String];
    pj_str_t dtmfDigits = pj_str(dtmf);
    pjsua_call_dial_dtmf(pjsipCallId, &dtmfDigits);
}

- (void)hangup {
    // Hangup the call
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    state = Terminated;
    pjsua_call_hangup(pjsipCallId, 0, NULL, NULL);
}

- (void)reject {
    // Answering the call with 486 (Busy Here) status code
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    state = Terminated;
    pjsua_call_answer(pjsipCallId, 486, NULL, NULL);
}

- (void)mute {
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (!muted) {
        pjsua_call_info call_info;
        pjsua_call_get_info(pjsipCallId, &call_info);
        pjsua_conf_disconnect(0, call_info.conf_slot);
        muted = YES;
    }
}

- (void)unmute {
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (muted) {
        pjsua_call_info call_info;
        pjsua_call_get_info(pjsipCallId, &call_info);
        pjsua_conf_connect(0, call_info.conf_slot);
        muted = NO;
    }
}

- (void) hold{
	pjsipCallId = getPjsuaCallId(pjsipCallId, callId);
	pjsua_call_info call_info;
	pjsua_call_get_info(pjsipCallId, &call_info);
	
	if (call_info.conf_slot != PJSUA_INVALID_ID) {
		pjsua_conf_disconnect(0, call_info.conf_slot);
	}
	int snd_status = -1;
	snd_status = pjsua_set_null_snd_dev();
}

- (void) unhold{
	//Wait for 5 secs for interrupting app to release audio devices.
	[NSThread sleepForTimeInterval:5.0];
	pjsipCallId = getPjsuaCallId(pjsipCallId, callId);
	int capture_dev = 0, playback_dev = 0;
	pjsua_get_snd_dev(capture_dev, playback_dev);
	pjsua_set_snd_dev(capture_dev, playback_dev);
	pjsua_call_info call_info;
	pjsua_call_get_info(pjsipCallId, &call_info);
	pjsua_conf_connect(0, call_info.conf_slot);
}

@end
