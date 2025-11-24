//
//  PlivoIncoming.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoIncoming.h"
#import <pjsua-lib/pjsua.h>
#import "UtilClass.h"
#import "Constants.h"

extern NSString *pjstrToNSStr(pj_str_t str);
extern pjsua_call_id getPjsuaCallId (pjsua_call_id pjsuaCallId, NSString *callId);
extern void triggerOnIncomingCallInvalidNotification(void);

static NSTimer *incomingInviteTimer;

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
@synthesize isOnHold;
@synthesize state;



- (id)init {
    self = [super init];
    muted = NO;
    pjsipCallId = -1;
    return self;
}

- (void)logDebug:(NSString *)msg
{
    [UtilClass logDebug:CLASSFILENAME message:msg];
}

- (void)answer {
    if ([self.callId length] == 0) {
        NSLog(@"Call id not present. Trying answer in on_incoming_call");
        [UtilClass setAnswerFlag:YES];
        incomingInviteTimer = [NSTimer timerWithTimeInterval:ANSWER_INVITE_CHECK_INTERVAL target:self selector:@selector(checkIncomingInviteTimer:) userInfo:nil repeats:NO];
        [[NSRunLoop mainRunLoop] addTimer:incomingInviteTimer forMode:NSDefaultRunLoopMode];
        [self logDebug:[NSString stringWithFormat:@"Invite timer started in answer state"]];
        return;
    }
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    // Answer the call
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsipCallId, &call_info);
    
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in answering call: call info could not be fetched: error code is [%d]", status]];
    } else {
        state = Ongoing;
        status = pjsua_call_answer(pjsipCallId, 200, NULL, NULL);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Error in answering call: error code is [%d]", status]];
        }
    }
}

- (void) checkIncomingInviteTimer:(NSTimer*)timer {
    [self logDebug:[NSString stringWithFormat:@"Checking Incoming Invite in answer state"]];
    if (![UtilClass getInviteFlag]) {
        [self logDebug:[NSString stringWithFormat:@"Invite did not come after %f seconds in answer state", ANSWER_INVITE_CHECK_INTERVAL]];
        triggerOnIncomingCallInvalidNotification();
    }
    incomingInviteTimer = nil;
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
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in sending digits: call id is invalid"];
        return;
    }
    char *dtmf = (char*)[digits UTF8String];
    pj_str_t dtmfDigits = pj_str(dtmf);
    pj_status_t status = pjsua_call_dial_dtmf(pjsipCallId, &dtmfDigits);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in sending digits: dial dtmf failed, error code is [%d]", status]];
    }
}

- (void)hangup {
    if (state != Ongoing) {
        [self logDebug:@"Error in hanging up call: there is no active call now"];
        return;
    }
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in hanging up call: call id isinvalid"];
        return;
    }
    state = Terminated;
    pj_status_t status = pjsua_call_hangup(pjsipCallId, 0, NULL, NULL);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in hanging up call: error code is [%d]", status]];
    }
}

- (void)reject {
    if ([self.callId length] == 0) {
        NSLog(@"Call id not present. Trying reject in on_incoming_call");
        [UtilClass setRejectFlag:YES];
        return;
    }
    if (state == Ongoing) {
        [self logDebug:@"Error in rejecting call: there is an active call now"];
        return;
    }
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in rejecting call: call id isinvalid"];
        return;
    }
    state = Terminated;
    pj_status_t status = pjsua_call_answer(pjsipCallId, 486, NULL, NULL);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in rejecting call: answering with 486 failed, error code is [%d]", status]];
    }
}

- (void)mute {
    if (muted) {
        [self logDebug:@"Error in muting call: call is already on mute"];
        return;
    }
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in muting call: call id is invalid"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsipCallId, &call_info);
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
    pjsipCallId = getPjsuaCallId(pjsipCallId, self.callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in unmuting call: call id is invalid"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsipCallId, &call_info);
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
    pjsipCallId = getPjsuaCallId(pjsipCallId, callId);
    if (pjsipCallId == -1) {
        [self logDebug:@"Error in holding call: call id is invalid"];
        return;
    }
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(pjsipCallId, &call_info);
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
    pjsipCallId = getPjsuaCallId(pjsipCallId, callId);
    if (pjsipCallId == -1) {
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
    
    status = pjsua_call_get_info(pjsipCallId, &call_info);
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
