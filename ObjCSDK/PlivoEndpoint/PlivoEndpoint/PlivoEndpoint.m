//
//  PlivoEndpoint.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#include "PlivoEndpoint.h"
#import <pjsua-lib/pjsua.h>
#import <pjsua-lib/pjsua_internal.h>
#import <Reachability/SEGReachability.h>
#import <AVFoundation/AVFoundation.h>

#define PLIVO_ENDPOINT_VER "2.0"

#define NO_LIMIT	(int)0x7FFFFFFF

/* Ringtones		    US	       UK  */
#define RINGBACK_FREQ1	    440	    /* 400 */
#define RINGBACK_FREQ2	    480	    /* 450 */
#define RINGBACK_ON	    2000    /* 400 */
#define RINGBACK_OFF	    4000    /* 200 */
#define RINGBACK_CNT	    1	    /* 2   */
#define RINGBACK_INTERVAL   4000    /* 2000 */
#define PATH_LENGTH	    PJ_MAXPATH
#define RING_FREQ1	    800
#define RING_FREQ2	    640
#define RING_ON		    200
#define RING_OFF	    100
#define RING_CNT	    3
#define RING_INTERVAL	    3000

#define MAX_AVI             4

pj_log_set_level(0);

/* static object for callbacks */
static id PlivoClientObject = nil;

/* static object for current outgoing call */
static PlivoOutgoing *curOutCall;

// To hold all the incoming call id's
NSMutableArray *incomingcallobj;

// To handle multiple rejects
NSMutableDictionary *incomingRejectHandler;


/* Pjsua application data */
static struct app_config
{
    pjsua_config	    cfg;
    pjsua_media_config	    media_cfg;
    pj_bool_t		    no_udp;
    pjsua_transport_config  tcp_cfg;
    pjsua_transport_config  rtp_cfg;
    pjsip_redirect_op	    redir_op;
    
    pjsua_acc_config	    acc_cfg[PJSUA_MAX_ACC];
    
    pj_pool_t		   *pool;
    /* Compatibility with older pjsua */
    
    unsigned		    tone_count;
    pjmedia_tone_desc	    tones[32];
    pjsua_conf_port_id	    tone_slots[32];
    pjsua_player_id	    wav_id;
    pjsua_conf_port_id	    wav_port;
    unsigned		    duration;
    
    float		    mic_level, speaker_level;
    
    int			    capture_dev, playback_dev;
    unsigned		    capture_lat, playback_lat;
    
    pj_bool_t		    no_tones;
    int			    ringback_slot;
    int			    ringback_cnt;
    pjmedia_port	   *ringback_port;
    int			    ring_slot;
    int			    ring_cnt;
    pjmedia_port	   *ring_port;
    
    unsigned		    aud_cnt;
    
    /* AVI to play */
    unsigned                avi_cnt;
    struct {
        pj_str_t		path;
        pjmedia_vid_dev_index	dev_id;
        pjsua_conf_port_id	slot;
    } avi[MAX_AVI];
    int			    avi_def_idx;
    
} app_config;


pj_status_t app_destroy(void);
/*
#if (defined(PJ_IPHONE_OS_HAS_MULTITASKING_SUPPORT) && \
PJ_IPHONE_OS_HAS_MULTITASKING_SUPPORT!=0) || \
defined(__IPHONE_4_0)
void keepAliveFunction(int timeout)
{
    int i;
    for (i=0; i<(int)pjsua_acc_get_count(); ++i) {
        if (!pjsua_acc_is_valid(i))
            continue;
        
        if (app_config.acc_cfg[i].reg_timeout < timeout)
            app_config.acc_cfg[i].reg_timeout = timeout;
        pjsua_acc_set_registration(i, PJ_TRUE);
    }
}
#endif
*/
/* Set default config. */
static void default_config(struct app_config *cfg)
{
    unsigned i;
    
    pjsua_config_default(&cfg->cfg);
    
    pjsua_media_config_default(&cfg->media_cfg);
    pjsua_transport_config_default(&cfg->tcp_cfg);
    pjsua_transport_config_default(&cfg->rtp_cfg);
    cfg->rtp_cfg.port = 4000;
    cfg->redir_op = PJSIP_REDIRECT_ACCEPT;
    cfg->duration = NO_LIMIT;
    cfg->wav_id = PJSUA_INVALID_ID;
    cfg->wav_port = PJSUA_INVALID_ID;
    cfg->mic_level = cfg->speaker_level = 1.0;
    cfg->capture_dev = PJSUA_INVALID_ID;
    cfg->playback_dev = PJSUA_INVALID_ID;
    cfg->capture_lat = PJMEDIA_SND_DEFAULT_REC_LATENCY;
    cfg->playback_lat = PJMEDIA_SND_DEFAULT_PLAY_LATENCY;
    cfg->ringback_slot = PJSUA_INVALID_ID;
    cfg->ring_slot = PJSUA_INVALID_ID;
    
    for (i=0; i<PJ_ARRAY_SIZE(cfg->acc_cfg); ++i)
        pjsua_acc_config_default(&cfg->acc_cfg[i]);
    
    cfg->aud_cnt = 1;
    
    cfg->avi_def_idx = PJSUA_INVALID_ID;
}


/**
 * Convert pjsip string to NSString
 */
NSString *pjstrToNSStr(pj_str_t str) {
    NSString *nsStr = [[NSString alloc] initWithBytes:str.ptr length:str.slen encoding:NSASCIIStringEncoding];
    return nsStr;
}

/**
 * Get PJSUA CALL ID.
 * This is not SIP Call ID, but pjsip internal call id
 */
pjsua_call_id getPjsuaCallId (pjsua_call_id pjsuaCallId, NSString *callId){
    int i;
    pjsua_call_id ids[100];
    unsigned int count = 100;
    pjsua_call_info call_info;
    pj_status_t status = pjsua_enum_calls(ids, &count);
    
    if (pjsuaCallId != -1) {/* we already get the id */
        return pjsuaCallId;
    }
    
    if (status != PJ_SUCCESS) {
        return -1;
    }
    for (i = 0; i < count; i++) {
        //get call info and compare it with our call id
        pjsua_call_get_info(ids[i], &call_info);
        if ([callId isEqual:pjstrToNSStr(call_info.call_id)]) {
            return ids[i];
        }
    }
    return -1;
}

/**
 * user_data as describe here :
 * http://www.pjsip.org/pjsip/docs/html/structpjsua__acc__config.htm#af6d109091c7130496c6014750f2c9216
 * We use it to save account info
 */

struct plivo_endpoint_user_data {
    bool registered;
    bool unregistered;
    bool on_login_notification_sent;
};


NSString* get_call_uuid(pjsua_call_id call_id) {
    pjsua_call_info call_info;
    
    pjsua_call_get_info(call_id, &call_info);
    pj_str_t call_uuid = call_info.call_id;
    const char *call_uuid_char = pj_strbuf(&call_uuid);
    
    NSString *call_uuid_ns = [NSString stringWithFormat:@"%s", call_uuid_char];
    
    return call_uuid_ns;
}

/* Function to check weather the call is incoming,
 Based on this function, events for incoming calls
 are triggered
 */
BOOL is_incoming(pjsua_call_id call_id) {
    NSString *call_uuid_ns = get_call_uuid(call_id);
    for (NSString* string in incomingcallobj) {
        if([call_uuid_ns isEqualToString:string]) {
            return YES;
        }
    }
    return NO;
}

void set_incoming(pjsua_call_id call_id) {
    NSString *call_uuid_ns = get_call_uuid(call_id);
    [incomingcallobj addObject:call_uuid_ns];
}

PlivoIncoming* plivo_incoming_object_with_extra_headers(pjsua_acc_id acc_id, pjsua_call_id call_id, NSDictionary *dictExtHdrs) {
    // Fetching call info, call_info would contain the
    // remote and local contact information, which would
    // be used to initialize the PlivoIncoming object.
    pjsua_call_info call_info;
    pjsua_call_get_info(call_id, &call_info);
    
    pj_str_t remote_contact = call_info.remote_info;
    pj_str_t local_contact = call_info.local_contact;
    
    const char *remoteContact = pj_strbuf(&remote_contact);
    const char *localContact = pj_strbuf(&local_contact);
    
    NSString* remoteContact_ns = [NSString stringWithUTF8String:remoteContact];
    NSString* localContact_ns = [NSString stringWithUTF8String:localContact];
    
    PlivoIncoming* call = [[PlivoIncoming alloc] init];
    call.accId = acc_id;
    call.callId = pjstrToNSStr(call_info.call_id);
    call.fromContact = remoteContact_ns;
    call.toContact = localContact_ns;
    call.extraHeaders = dictExtHdrs;

    pjsip_uri *parsed_uri = pjsip_parse_uri(app_config.pool, (char*)remoteContact,pj_strlen(&remote_contact), 0);
    
    pjsip_sip_uri *uri = (pjsip_sip_uri *) pjsip_uri_get_uri(parsed_uri);
    
    NSString* remoteUser_ns = [NSString stringWithUTF8String:pj_strbuf(&uri->user)];
    
    NSString* remoteUser = [remoteUser_ns substringToIndex:uri->user.slen];
    
    call.fromUser = remoteUser;
    
    return call;
}

PlivoIncoming* plivo_incoming_object(pjsua_acc_id acc_id, pjsua_call_id call_id)
{
    NSDictionary *extHdrs = [NSDictionary dictionary];
    return plivo_incoming_object_with_extra_headers(acc_id, call_id, extHdrs);
}


// A pathetic function to check if the reject for an incoming call has already been
// sent. Major rewrite needed.
// TODO: Check why multiple call_id is generated for a single call
BOOL checkRejectSent(pjsua_call_id call_id) {
    NSString* call_uuid = get_call_uuid(call_id);
    BOOL proceed = [[incomingRejectHandler objectForKey:call_uuid] boolValue];
    
    if (proceed) {
        return FALSE;
    }
    else  {
        [incomingRejectHandler setObject:[NSNumber numberWithBool:TRUE] forKey:call_uuid];
        return TRUE;
    }
}


/*
 * Handler when invite state has changed.
 */
static void on_call_state(pjsua_call_id call_id, pjsip_event *e) {
    PJ_UNUSED_ARG(e);
    
    pjsua_call_info call_info;
    
    BOOL incomingcall = is_incoming(call_id);
    pjsua_call_get_info(call_id, &call_info);
    pjsua_acc_id acc_id = call_info.acc_id;
    
    if (incomingcall) {
        // Send out all incoming notifications
        // Check if the state is disconnected and the last status code, in
        // this case, incoming reject event will be sent
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 487) {
            // Send incoming reject
            PlivoIncoming *incoming = plivo_incoming_object(acc_id, call_id);
            [PlivoClientObject onIncomingCallRejectedNotification:incoming];
        }
        else if(call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 200) {
            // Send incoming hangup
            PlivoIncoming *incoming = plivo_incoming_object(acc_id, call_id);
            [PlivoClientObject onIncomingCallHangupNotification:incoming];
        }
    }
    else {
        // Call is starting
        if (call_info.state == PJSIP_INV_STATE_CALLING) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Dialing;
            [PlivoClientObject onOutgoingCallNotification:outgoing];
        }

        if (call_info.state == PJSIP_INV_STATE_EARLY) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Ringing;
            [PlivoClientObject onOutgoingCallRingingNotification:outgoing];
        }

        // Notify the outbound call being answered.
        if (call_info.state == PJSIP_INV_STATE_CONFIRMED) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Ongoing;
            [PlivoClientObject onOutgoingCallAnsweredNotification:outgoing];
        }
        
        // Call canceled or timeout from the other side before answering
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 486) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            [PlivoClientObject onOutgoingCallRejectedNotification:outgoing];
        }
        
        // Check if the number is invalid
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 404) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            [PlivoClientObject onOutgoingCallInvalidNotification:outgoing];
        }
        
        // Call disconnected after answering
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 200) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            [PlivoClientObject onOutgoingCallHangupNotification:outgoing];
        }
    }
}

static BOOL isExtHdr(NSString *line)
{
    NSRange range = [line rangeOfString:@"X-PH"];
    NSRange range2 = [line rangeOfString:@"X-Ph"];
    if (range.location == NSNotFound && range2.location == NSNotFound) {
        return NO;
    }
    return YES;
}

NSString *getExtHdrName(NSString *line)
{
    NSRange range = [line rangeOfString:@":"];
    return [line substringToIndex:range.location];
}

NSString *getExtHdrVal(NSString *line) {
    NSRange range = [line rangeOfString:@":"];
    return [line substringFromIndex:range.location];
}

static NSDictionary * getIncExtHdr(pjsip_rx_data *rdata)
{
    int max_len = 1000; //max header line len
    pjsip_hdr hdr = rdata->msg_info.msg->hdr;
    pjsip_hdr *it = hdr.next;
    int i = 0;
    char buf[max_len + 1];
    int len;
    NSString *line;
    NSMutableDictionary *mutableDict = [NSMutableDictionary dictionary];

    while (it && it != &hdr && i++ < 100) {
        if (it->name.slen < 1 || it->name.slen > max_len) {
            break;
        }
        len = it->vptr->print_on(it, buf, max_len);
        buf[len] = '\0';
        line = [NSString stringWithCString:buf encoding:NSASCIIStringEncoding];
        if (isExtHdr(line) == YES) {
            //NSLog(@"Line = %.*s", len, buf);
            NSString *name = getExtHdrName(line);
            NSString *val = getExtHdrVal(line);
            //NSLog(@"name = %@ val = %@", name, val);
            [mutableDict setObject:val forKey:name];
        }
        it = it->next;
    }
    NSDictionary *extHdrsDict = [mutableDict copy];
    return extHdrsDict;
}

/**
 * Handler when there is incoming call.
 */
static void on_incoming_call(pjsua_acc_id acc_id, pjsua_call_id call_id, pjsip_rx_data *rdata) {
    NSDictionary *dicExtHdrs = getIncExtHdr(rdata);
    PlivoIncoming* incoming = plivo_incoming_object_with_extra_headers(acc_id, call_id, dicExtHdrs);
    incoming.state = Ringing;
    
    // Adding call_id to incomingcallobj if not present. This is used so we don't
    // send multiple notifications for the same SIP call UUID
    BOOL incomingcall = is_incoming(call_id);
    
    if (!incomingcall) {
        set_incoming(call_id);
        [PlivoClientObject onIncomingCallNotification:incoming];
    }
}

/*
 * Callback on media state changed event.
 * The action may connect the call to sound device, to file, or
 * to loop the call.
 */
static void on_call_media_state(pjsua_call_id call_id) {
    pjsua_call_info call_info;
    pjsua_call_get_info(call_id, &call_info);
    
    // Connecting audio here
    
    if (call_info.media_status == PJSUA_CALL_MEDIA_ACTIVE) {
        pjsua_conf_connect(call_info.conf_slot, 0);
        pjsua_conf_connect(0, call_info.conf_slot);
    }
}

/*
 * DTMF callback.
 */
static void call_on_dtmf_callback(pjsua_call_id call_id, int dtmf) {
    pjsua_call_info call_info;
    pjsua_call_get_info(call_id, &call_info);
    
    // Since we receive the dtmf as the ASCII character, converting it
    // to integer by substracting 48.
    dtmf = dtmf - 48;
    NSString* digit = [NSString stringWithFormat:@"%d", dtmf];
    [PlivoClientObject onIncomingDigitNotification:digit];
}

/*
 * Handler registration status has changed.
 */
static void on_reg_state(pjsua_acc_id acc_id) {
    pjsua_acc_info acc_info;
    pjsua_acc_get_info(acc_id, &acc_info);

    
    //PJ_LOG(3, ("PlivoEndpoint.m", "STATUS NOW: %s", acc_info->status));
    
    // NSLog(@"Status NOW: @%d", acc_info.status);
    
    // Send success notification only if we receive a 200 OK
    // TODO: Filter for more status message and return appropriately
    
    struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
    
    // NSLog(@"Registered State: @%d", userdata->registered);
    // NSLog(@"Unregistered State: @%d", userdata->unregistered);
    // NSLog(@"Login Notification Sent State: @%d", userdata->on_login_notification_sent);
    
    
    if (acc_info.status == PJSIP_SC_OK){
        
        bool login_data_sent = userdata->on_login_notification_sent;
        bool unregistered = userdata->unregistered;
        
        if (login_data_sent == false) {
            userdata->on_login_notification_sent = true;
            userdata->registered = true;
            // Setting user data OnLogin notification sent to true for the account.
            pjsua_acc_set_user_data(acc_id, userdata);
            [PlivoClientObject onLoginNotification];
        } else if (login_data_sent == true && unregistered == true) {
            // pjsua_acc_del(acc_id);
            [PlivoClientObject onLogoutNotification];
        }
    }
    else if (PJSIP_IS_STATUS_IN_CLASS(acc_info.status, 400)) {
        [PlivoClientObject onLoginFailedNotification];
    }
    // Internet is not available
    else if (acc_info.status == 502) {
        [PlivoClientObject onLoginFailedNotification];
    }

}

/* Call when the application exits
 */
pj_status_t app_destroy(void) {
    pj_status_t status;
    unsigned i;
    
    /* Close avi devs and ports */
    for (i=0; i<app_config.avi_cnt; ++i) {
        if (app_config.avi[i].slot != PJSUA_INVALID_ID)
            pjsua_conf_remove_port(app_config.avi[i].slot);
    }
    
    /* Close ringback port */
    if (app_config.ringback_port &&
        app_config.ringback_slot != PJSUA_INVALID_ID)
    {
        pjsua_conf_remove_port(app_config.ringback_slot);
        app_config.ringback_slot = PJSUA_INVALID_ID;
        pjmedia_port_destroy(app_config.ringback_port);
        app_config.ringback_port = NULL;
    }
    
    /* Close ring port */
    if (app_config.ring_port && app_config.ring_slot != PJSUA_INVALID_ID) {
        pjsua_conf_remove_port(app_config.ring_slot);
        app_config.ring_slot = PJSUA_INVALID_ID;
        pjmedia_port_destroy(app_config.ring_port);
        app_config.ring_port = NULL;
    }
    
    /* Close tone generators */
    for (i=0; i<app_config.tone_count; ++i) {
        pjsua_conf_remove_port(app_config.tone_slots[i]);
    }
    
    if (app_config.pool) {
        pj_pool_release(app_config.pool);
        app_config.pool = NULL;
    }
    
    status = pjsua_destroy();
    
    pj_bzero(&app_config, sizeof(app_config));
    
    return status;
}

/* Main Public Implementation of PlivoEndpoint
 */
@implementation PlivoEndpoint {
    BOOL debugFlag;
    pj_pool_t *pool;
    pjsua_acc_id acc_id;
    pjsua_media_config media_cfg;
}

@synthesize delegate;

@synthesize accId;
- (void)setAccId:(int)accIdImpl {
    acc_id = accIdImpl;
}

- (id) init
{
    return [self initWithDebug:NO];
}

static void nslog(int level, const char *data, int len){
    NSLog(@"%s",data);
}


- (id)initWithDebug:(BOOL)isDebug
{
    
    // Initializing global incomingcallobj. This NSMutableArray
    // hold the data of the call which would make sure only
    // one incoming notification is triggered per call id.
    // Due to some reinvites, multiple calls could be spawned
    // for the same SIP call UUID.
    incomingcallobj = [[NSMutableArray alloc] init];
    
    incomingRejectHandler = [[NSMutableDictionary alloc] init];
    
    self = [super init];
    debugFlag = NO;
    
    // Assigning PlivoClientObject to self, as it is used to trigger
    // notifications of the call.
    PlivoClientObject = self;
    
    // Setting the state of the endpoint to Unregistered.
    state = UnRegistered;
    
    unsigned i;
    pj_status_t status;
    
    /* Create pjsua */
    status = pjsua_create();
    
    /* Create pool for application */
    app_config.pool = pjsua_pool_create("plivo-ios", 1000, 1000);
    
    /* Initialize default config */
    default_config(&app_config);
    
    /* Initialize application callbacks */
    app_config.cfg.cb.on_call_state = &on_call_state;
    app_config.cfg.cb.on_call_media_state = &on_call_media_state;
    app_config.cfg.cb.on_incoming_call = &on_incoming_call;
    app_config.cfg.cb.on_dtmf_digit = &call_on_dtmf_callback;
    app_config.cfg.cb.on_reg_state = &on_reg_state;
    
    // Adding plivo User-Agent
    NSString *userAgent = [[NSString alloc] initWithFormat:@"PlivoIOSSDK-v%s", PLIVO_ENDPOINT_VER];
    pj_str_t user_agent = pj_str((char*)[userAgent UTF8String]);
    app_config.cfg.user_agent = user_agent;
    
    pjsua_media_config_default(&media_cfg);
    
    /* Set sound device latency */
    if (app_config.capture_lat > 0)
        media_cfg.snd_rec_latency = app_config.capture_lat;
    if (app_config.playback_lat)
        media_cfg.snd_play_latency = app_config.playback_lat;
    
    // Setting quality, maybe set the quality to 1 for
    // low bandwidth codecs, and to 10 for high bandwidth.
    // Currently using G711, PCMU
    
    /* uncommnet following lines to enable stun server */
//    app_config.cfg.stun_srv_cnt = 5;
//    
//    app_config.cfg.stun_srv[0] = pj_str("stun.l.google.com:19302");
//    app_config.cfg.stun_srv[1] = pj_str("stun1.l.google.com:19302");
//    app_config.cfg.stun_srv[2] = pj_str("stun2.l.google.com:19302");
//    app_config.cfg.stun_srv[3] = pj_str("stun3.l.google.com:19302");
//    app_config.cfg.stun_srv[4] = pj_str("stun4.l.google.com:19302");
    
    // Logging
    pjsua_logging_config log_cfg;
    pjsua_logging_config_default(&log_cfg);
    
    log_cfg.level = 5;
    log_cfg.console_level = 4;
    log_cfg.msg_logging = 1;
    
    log_cfg.cb = nslog;
    
    /* Initialize pjsua */
    status = pjsua_init(&app_config.cfg, &log_cfg,
                        &media_cfg);
    
    pj_log_set_log_func(nslog);
    
    /* Optionally registers tone players */
    for (i=0; i<app_config.tone_count; ++i) {
        pjmedia_port *tport;
        char name[80];
        pj_str_t label;
        pj_status_t status;
        
        pj_ansi_snprintf(name, sizeof(name), "tone-%d,%d",
                         app_config.tones[i].freq1,
                         app_config.tones[i].freq2);
        label = pj_str(name);
        status = pjmedia_tonegen_create2(app_config.pool, &label,
                                         8000, 1, 160, 16,
                                         PJMEDIA_TONEGEN_LOOP,  &tport);
        
        status = pjsua_conf_add_port(app_config.pool, tport,
                                     &app_config.tone_slots[i]);
        
        status = pjmedia_tonegen_play(tport, 1, &app_config.tones[i], 0);
        
    }
    
    /* Create ringback tones */
    if (app_config.no_tones == PJ_FALSE) {
        unsigned samples_per_frame;
        
        samples_per_frame = app_config.media_cfg.audio_frame_ptime *
        app_config.media_cfg.clock_rate *
        app_config.media_cfg.channel_count / 1000;
    }
    
    pjsua_transport_id transport_id_tcp = -1;
    pjsip_transport_type_e tcp_type = PJSIP_TRANSPORT_TCP;
    
    status = pjsua_transport_create(tcp_type,
                                    &app_config.tcp_cfg,
                                    &transport_id_tcp);
    
    /* Set no-sound device for call kit integration */
    pjsua_set_no_snd_dev();
    /*
    if (app_config.capture_dev  != PJSUA_INVALID_ID ||
        app_config.playback_dev != PJSUA_INVALID_ID)
    {
        status = pjsua_set_snd_dev(app_config.capture_dev,
                                   app_config.playback_dev);
    }
    */
    
    // Initializing ringtone
    int	ringback_slot;
    unsigned  samples_per_frame;
    pjmedia_tone_desc tone[RING_CNT+RINGBACK_CNT];
    pj_str_t name;
    
    
    
    pjmedia_port *ringback_port;
    
    samples_per_frame = media_cfg.audio_frame_ptime * media_cfg.clock_rate * media_cfg.channel_count / 1000;
    
    name = pj_str("ringback");
    
    status = pjmedia_tonegen_create2(app_config.pool, &name,
                                     media_cfg.clock_rate,
                                     media_cfg.channel_count,
                                     samples_per_frame,
                                     16, PJMEDIA_TONEGEN_LOOP,
                                     &ringback_port);
    
    pj_bzero(&tone, sizeof(tone));
    
    for (i=0; i<RINGBACK_CNT; ++i) {
	    tone[i].freq1 = RINGBACK_FREQ1;
	    tone[i].freq2 = RINGBACK_FREQ2;
	    tone[i].on_msec = RINGBACK_ON;
	    tone[i].off_msec = RINGBACK_OFF;
	}
    
    tone[RINGBACK_CNT-1].off_msec = RINGBACK_INTERVAL;
    
    pjmedia_tonegen_play(ringback_port, RINGBACK_CNT, tone,
                         PJMEDIA_TONEGEN_LOOP);
    
    status = pjsua_conf_add_port(app_config.pool, ringback_port, &ringback_slot);
    
    pjsua_start();
    
    if ([[SEGReachability reachabilityForLocalWiFi] currentReachabilityStatus] != SEGReachableViaWiFi) {
        pj_str_t codec_id = pj_str("pcmu");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST);
        
        codec_id = pj_str("gsm");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-1);
        
        codec_id = pj_str("pcma");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-2);
        
    }
    else {
        pj_str_t codec_id = pj_str("g722");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST);
        
        codec_id = pj_str("pcma");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-1);
        
        codec_id = pj_str("pcmu");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-2);
        
        codec_id = pj_str("gsm");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-3);
        
        codec_id = pj_str("speex/8000");
        pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-4);
    }
    
    // Setting acc_id to -1
    acc_id = -1;
    
    return self;
}

- (void)configureAudioDevice{
    // Configure the audio session
    AVAudioSession *sessionInstance = [AVAudioSession sharedInstance];
    
    // we are going to play and record so we pick that category
    NSError *error = nil;
    [sessionInstance setCategory:AVAudioSessionCategoryPlayAndRecord error:&error];
    
    // set the mode to voice chat
    [sessionInstance setMode:AVAudioSessionModeVoiceChat error:&error];
    
    /*      TODO:
     +        // add interruption handler
     +        [[NSNotificationCenter defaultCenter] addObserver:self
     +                                                 selector:@selector(handleInterruption:)
     +                                                     name:AVAudioSessionInterruptionNotification
     +                                                   object:sessionInstance];
     +
     +        // we don't do anything special in the route change notification
     +        [[NSNotificationCenter defaultCenter] addObserver:self
     +                                                 selector:@selector(handleRouteChange:)
     +                                                     name:AVAudioSessionRouteChangeNotification
     +                                                   object:sessionInstance];
     +
     +        // if media services are reset, we need to rebuild our audio chain
     +        [[NSNotificationCenter defaultCenter]	addObserver:	self
     +                                                 selector:	@selector(handleMediaServerReset:)
     +                                                     name:	AVAudioSessionMediaServicesWereResetNotification
     +                                                   object:	sessionInstance];
     +*/
    NSLog(@"configureAudioDevice");
}

- (void)startAudioDevice{
    pj_status_t status;
    status = pjsua_set_snd_dev(PJMEDIA_AUD_DEFAULT_CAPTURE_DEV,
                               PJMEDIA_AUD_DEFAULT_PLAYBACK_DEV);
    if (status != PJ_SUCCESS)
        NSLog(@"Failure in enabling sound device");
    /*
    if (app_config.capture_dev  != PJSUA_INVALID_ID ||
        app_config.playback_dev != PJSUA_INVALID_ID)
    {
        status = pjsua_set_snd_dev(app_config.capture_dev,
                                   app_config.playback_dev);
    }
    */
    NSLog(@"startAudioDevice");
}

- (void)stopAudioDevice{
    /* Set no-sound device for call kit integration */
    pjsua_set_no_snd_dev();
    NSLog(@"stopAudioDevice");
}


- (void)relayVoipPushNotification:(NSDictionary *)pushinfo{
    NSDictionary* dic = [pushinfo objectForKey:@"aps"];
    if (dic == nil)
        return;
    
    NSString* label = [dic objectForKey:@"label"];
    NSString* index = [dic objectForKey:@"index"];
    NSString* registrar = [dic objectForKey:@"registrar"];
    NSString* alert = [dic objectForKey:@"alert"];
    NSString* sound = [dic objectForKey:@"sound"];
    NSLog(@"Label %@",label);
    NSLog(@"Index %@",index);
    NSLog(@"Registrar %@",registrar);
    NSLog(@"Alert %@",alert);
    NSLog(@"Sound %@",sound);
    
    pjsua_acc_config acc_cfg;
    struct pjsip_generic_string_hdr LabelHeader,IndexHeader;
    pj_str_t name = pj_str("X-Label");
    pj_str_t value = pj_str((char*)[label UTF8String]);
    pjsip_generic_string_hdr_init2(&LabelHeader, &name, &value);

    pj_str_t name1 = pj_str("X-Index");
    pj_str_t value1 = pj_str((char*)[index UTF8String]);
    pjsip_generic_string_hdr_init2(&IndexHeader, &name1, &value1);
    
    pjsua_acc_get_config(acc_id, app_config.pool,&acc_cfg);
    /* remove old X-Label and X-Index from the reg_hdr_list */
    
    // Iterate list nodes.
    struct pjsip_hdr *it,*tmpIt;
    
    it = acc_cfg.reg_hdr_list.next;
    while (it != &acc_cfg.reg_hdr_list) {
        if(pj_strcmp(&name, &it->name)==0 || pj_strcmp(&name1, &it->name)==0){
            tmpIt = it->next;
            pj_list_erase(it);
            it = tmpIt;
        }else{
            it = it->next;
        }
    }
    
    pj_list_push_back(&acc_cfg.reg_hdr_list, &LabelHeader);
    pj_list_push_back(&acc_cfg.reg_hdr_list, &IndexHeader);
    
    NSString* proxy = [NSString stringWithFormat:@"sip:%@;transport=tcp", registrar];

    NSLog(@"Proxy %@",proxy);
    NSLog(@"Count %d",acc_cfg.proxy_cnt);
    
    pj_str_t pjProxy = pj_str((char*)[proxy UTF8String]);
    
    acc_cfg.proxy_cnt = 0;
    
    pj_strdup_with_null(app_config.pool, &acc_cfg.proxy[acc_cfg.proxy_cnt++], &pjProxy);
    
    // acc_cfg.proxy[acc_cfg.proxy_cnt] = pjProxy;
    
    // pj_strncpy_with_null(&acc_cfg.proxy[acc_cfg.proxy_cnt], &pjProxy, pj_strlen(&pjProxy)+1);
    
    pj_status_t status = pjsua_acc_modify(acc_id, &acc_cfg);
    if (status != PJ_SUCCESS)
        PJ_PERROR(1,(THIS_FILE, status, "Error modifying account %d",current_acc));
}

- (void)registerToken:(NSData*)token{
    const unsigned *tokenBytes = [token bytes];
    NSString *hexToken = [NSString stringWithFormat:@"%08x%08x%08x%08x%08x%08x%08x%08x",
                          ntohl(tokenBytes[0]), ntohl(tokenBytes[1]), ntohl(tokenBytes[2]),
                          ntohl(tokenBytes[3]), ntohl(tokenBytes[4]), ntohl(tokenBytes[5]),
                          ntohl(tokenBytes[6]), ntohl(tokenBytes[7])];
    
    NSLog(@"Hex Apple Token %@",hexToken);
    
    pjsua_acc_config acc_cfg;
    struct pjsip_generic_string_hdr CustomHeader;
    pj_str_t name = pj_str("AppleToken");
    pj_str_t value = pj_str((char*)[hexToken UTF8String]);
    pjsip_generic_string_hdr_init2(&CustomHeader, &name, &value);
    
    pjsua_acc_get_config(acc_id, app_config.pool,&acc_cfg);

    pj_list_push_back(&acc_cfg.reg_hdr_list, &CustomHeader);
    
    pj_status_t status = pjsua_acc_modify(acc_id, &acc_cfg);
    if (status != PJ_SUCCESS)
        PJ_PERROR(1,(THIS_FILE, status, "Error modifying account %d",current_acc));
    
}

- (void)login:(NSString *)username AndPassword:(NSString *)password
{
    
    // NSLog(@"Account ID At Login: %d", acc_id);
    
    if (acc_id > -1) {
        struct plivo_endpoint_user_data *pjsip_userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
        if (pjsip_userdata->registered == true) {
            // NSLog(@"Endpoint already registered, returning blank");
            return;
        }
    }
    
    char *user = (char*)[username UTF8String];
    char *pass = (char*)[password UTF8String];
    pj_status_t status;
    
    // Creating an account config object
    pjsua_acc_config acc_cfg;
    pjsua_acc_config_default(&acc_cfg);
    
    /* un-comment followoing line to start sdp port from the 20000 */
//    acc_cfg.rtp_cfg.port = 20000;
//    acc_cfg.rtp_cfg.port_range = 20000;
    
    //The full SIP URL for the account. The value can take name address or URL format, and will look something
    // like "sip:account@serviceprovider".
    // This field is mandatory.
    char *acc_cfg_id =  (char*)[[NSString stringWithFormat:@"sip:%@@phone.test.plivo.com;transport=tcp", username] UTF8String];
    acc_cfg.id = pj_str(acc_cfg_id);
    
    // This is the URL to be put in the request URI for the registration, and will look something like
    // "sip:serviceprovider". This field should be specified if registration is desired. If the value is empty, no
    // account registration will be performed.
    acc_cfg.reg_uri = pj_str("sip:phone.test.plivo.com;transport=tcp");
    
    // Number of credentials in the credential array.
    acc_cfg.cred_count = 1;
    
    acc_cfg.cred_info[0].scheme = pj_str("Digest");
    acc_cfg.cred_info[0].realm = pj_str("*");
    acc_cfg.cred_info[0].username = pj_str(user);
    acc_cfg.cred_info[0].data_type = 0;
    acc_cfg.cred_info[0].data = pj_str(pass);
    acc_cfg.proxy[acc_cfg.proxy_cnt++] = pj_str("sip:phone.test.plivo.com;transport=tcp");
    
    /*
     increase registration timeout to 700. We choose this value because setKeepAliveTimeoutHandler
     min period is 600 seconds*/
    acc_cfg.reg_timeout = 3600*24*30; /* 30 days seconds */
    acc_cfg.ka_interval = 0;
    
    if (acc_id > 0) {
        pjsua_acc_del(acc_id-1);
    }
    
    
    status = pjsua_acc_add(&acc_cfg, PJ_TRUE, &acc_id);
    // NSLog(@"Status of registration, %s", status);
    if (status == PJ_SUCCESS) {
        struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pj_pool_alloc(app_config.pool, sizeof(struct plivo_endpoint_user_data));
        
        userdata->on_login_notification_sent = false;
        userdata->registered = false;
        userdata->unregistered = false;
        
        pjsua_acc_set_user_data(acc_id, (void *)userdata);
        state = Registered;
    }
}

- (void)keepAlive
{
    pjsua_acc_set_registration(acc_id, PJ_TRUE);
}

- (void)logout
{
    pj_status_t status;
    struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
    userdata->unregistered = true;
    userdata->registered = false;
    pjsua_acc_set_user_data(acc_id, userdata);
    
    status = pjsua_acc_set_registration(acc_id, PJ_FALSE);
    if (status == PJ_SUCCESS) {
        state = UnRegistered;
    }
}

- (PlivoOutgoing*)createOutgoingCall {
    PlivoOutgoing* call = [[PlivoOutgoing alloc] init];
    call.accId = acc_id;
    curOutCall = call;
    return call;
}

/**
 * log debug message to console.
 */
- (void)logDebug:(NSString *)msg
{
    if (debugFlag == YES) {
        NSLog(@"PlivoiOSSDK | %@", msg);
    }
}

/* Notification functions to call delegate */

- (void)onLoginNotification {
    [self logDebug:@"onLogin"];
    if ([self.delegate respondsToSelector: @selector(onLogin)]) {
        [delegate onLogin];
    }
}

- (void)onLoginFailedNotification {
    [self logDebug:@"onLoginFailed"];
    if ([self.delegate respondsToSelector: @selector(onLoginFailed)]) {
        [delegate onLoginFailed];
    }
}

- (void)onLogoutNotification {
    [self logDebug:@"onLogout"];
    if ([self.delegate respondsToSelector: @selector(onLogout)]) {
        [delegate onLogout];
    }
}

// Incoming Call Notification
- (void)onIncomingCallNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCall"];
    if ([self.delegate respondsToSelector: @selector(onIncomingCall:)]) {
        [delegate onIncomingCall:incoming];
    }
}

- (void)onIncomingCallRejectedNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCallRejected"];
    if ([self.delegate respondsToSelector: @selector(onIncomingCallRejected:)]) {
        [delegate onIncomingCallRejected:incoming];
    }
}

- (void)onIncomingCallHangupNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCallHangup"];
    if ([self.delegate respondsToSelector: @selector(onIncomingCallHangup:)]) {
        [delegate onIncomingCallHangup:incoming];
    }
}

// Incoming DTMF tones received
- (void)onIncomingDigitNotification:(NSString*)digit {
    [self logDebug:@"onIncomingDigit"];
    if ([self.delegate respondsToSelector: @selector(onIncomingDigit:)]) {
        [delegate onIncomingDigit:digit];
    }
}
- (void)onOutgoingCallNotification:(PlivoOutgoing *)outgoing {
    [self logDebug:@"onCalling"];
    if ([self.delegate respondsToSelector: @selector(onCalling:)]) {
        [delegate onCalling:outgoing];
    }
}

- (void)onOutgoingCallRingingNotification:(PlivoOutgoing*) outgoing {
    [self logDebug:@"onOutgoingCallRinging"];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallRinging:)]) {
        [delegate onOutgoingCallRinging:outgoing];
    }
}

- (void)onOutgoingCallAnsweredNotification:(PlivoOutgoing*)outgoing {
    [self logDebug:@"onOutgoingCallAnswered"];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallAnswered:)]) {
        [delegate onOutgoingCallAnswered:outgoing];
    }
}

- (void)onOutgoingCallRejectedNotification:(PlivoOutgoing*)outgoing {
    [self logDebug:@"onOutgoingCallRejected"];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallRejected:)]) {
        [delegate onOutgoingCallRejected:outgoing];
    }
}

- (void)onOutgoingCallInvalidNotification:(PlivoOutgoing *)outgoing {
    [self logDebug:@"onOutgoingCallInvalid"];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallInvalid:)]) {
        [delegate onOutgoingCallInvalid:outgoing];
    }
}

- (void)onOutgoingCallHangupNotification:(PlivoOutgoing*)outgoing {
    [self logDebug:@"onOutgoingCallHangup"];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallHangup:)]) {
        [delegate onOutgoingCallHangup:outgoing];
    }
}

+ (void)resetEndpoint {
    pjsua_destroy();
}


@end
