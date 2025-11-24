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
#import "SEGReachability.h"
#import "NWPathChecker.h"
#import "SocketConnect.h"
#import "RtpStats.h"
#import <AVFoundation/AVFoundation.h>
#import "Constants.h"
#import "UtilClass.h"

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

#define MAX_ENDPOINT_LENGTH             212


pj_log_set_level(6);

/* static object for callbacks */
static id PlivoClientObject = nil;

/* static object for current outgoing call */
static PlivoOutgoing *curOutCall;

/* static object for current incoming call */
static PlivoIncoming *curIncomingCall;

// To hold all the incoming call id's
NSMutableArray *incomingcallobj;

// To hold outgoing call id
NSMutableArray *outgoingcallobj;

// To handle multiple rejects
NSMutableDictionary *incomingRejectHandler;

NSMutableDictionary *initOptions;

//Added by Siva on 29th Jan
static pjsip_transport *the_transport;

static BOOL isLoggedin, isInvalidInvite;

//isSipToSipInvite says whether incoming call coming from PPNS or SIP to SIP
static BOOL isSipToSipInvite = YES;

static NSTimer *statsTimer, *audioTimer, *ringTimer;

static NSMutableArray *statsBuffer;

static int statsCounter;

static int registrationTimeout = 3600*24*60;

static NSDate *lastNetworkChange;

unsigned avg_tx_level, avg_rx_level;

SEGReachability *internetReach;

SocketConnect *socketConnect;

RtpStats *rtpstats;

NWPathChecker *pathChecker;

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

/* call stats data */
static struct stats_config
{
    NSString *username;
    NSString *password;
    NSString *stats_key;
    NSString *call_uuid;
    NSString *last_xcall_uuid;
    NSString *msg;
    NSString *info;
    NSNumber *answer_time;
    NSNumber *call_confirmed_time;
    NSNumber *call_initiation_time;
    NSString *hangup_party;
    NSString *hangup_reason;
    NSNumber *hangup_time;
    NSNumber *postDialDelayEndTime;
    NSNumber *ring_start_time;
    NSNumber *call_progress_time;
    NSString *x_call_uuid;
    NSString *last_call_uuid;
    NSString *last_stats_key;
    BOOL rtp_enabled;
} stats_config;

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
    pjsua_call_id       pjsip_internal_call_id;
    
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

- (id) init
{
    return [self initWithDebug:NO:nil];
}

- (id) init:(NSDictionary *)options
{
    initOptions = [[NSMutableDictionary alloc] init];
    [initOptions setObject:[NSNumber numberWithBool:FALSE] forKey:@"debug"];
    if ([options objectForKey:@"debug"] && [options[@"debug"] boolValue]) {
        [initOptions setObject:[NSNumber numberWithBool:TRUE] forKey:@"debug"];
    }
    return [self initWithDebug:[initOptions[@"debug"] boolValue]:options];
}

- (id)initWithDebug:(BOOL)isDebug
{
    return [self initWithDebug:isDebug:nil];
}

static void nslog(int level, const char *data, int len){
    NSLog(@"%s",data);
}

- (id)initWithDebug:(BOOL)isDebug :(NSDictionary *)options
{
    
    // Initializing global incomingcallobj. This NSMutableArray
    // hold the data of the call which would make sure only
    // one incoming notification is triggered per call id.
    // Due to some reinvites, multiple calls could be spawned
    // for the same SIP call UUID.
    initOptions = [[NSMutableDictionary alloc] init];
    [initOptions setObject:[NSNumber numberWithBool:TRUE] forKey:@"enableTracking"];
    if ([options objectForKey:@"enableTracking"] && ![options[@"enableTracking"] boolValue]) {
        [initOptions setObject:[NSNumber numberWithBool:FALSE] forKey:@"enableTracking"];
    }
    checkBitrate(options);
    
    rtpstats = [[RtpStats alloc] init];
    
    incomingcallobj = [[NSMutableArray alloc] init];
    
    outgoingcallobj = [[NSMutableArray alloc] init];
    
    socketConnect = [[SocketConnect alloc] init];
    
    incomingRejectHandler = [[NSMutableDictionary alloc] init];
    
    statsBuffer = [[NSMutableArray alloc] init];
    
    pathChecker = [[NWPathChecker alloc] init];
    
    self = [super init];
    [UtilClass setDebugFlag:isDebug];
    
    // Assigning PlivoClientObject to self, as it is used to trigger
    // notifications of the call.
    PlivoClientObject = self;
    
    // Setting the state of the endpoint to Unregistered.
    state = UnRegistered;
    isLoggedin = false;
    lastNetworkChange = [NSDate date];
    unsigned i;
    pj_status_t status;
    
    /* Create pjsua */
    status = pjsua_create();
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Init: error in creating pjsua, error code is: %d", status]];
        return nil;
    }
    /* Create pool for application */
    app_config.pool = pjsua_pool_create("plivo-ios", 1000, 1000);
    
    /* Initialize default config */
    default_config(&app_config);
    
    /* Initialize application callbacks */
    app_config.cfg.cb.on_call_state = &on_call_state;
    app_config.cfg.cb.on_call_media_state = &on_call_media_state;
    app_config.cfg.cb.on_incoming_call = &on_incoming_call;
    app_config.cfg.cb.on_dtmf_digit = &call_on_dtmf_callback;
    app_config.cfg.cb.on_reg_state2 = &on_reg_state2;
    app_config.cfg.cb.on_reg_started2 = &on_reg_started2;
    
    // Adding plivo User-Agent
    NSString *userAgent = [[NSString alloc] initWithFormat:@"PlivoIOSSDK-v%@", PLIVO_ENDPOINT_VER];
    pj_str_t user_agent = pj_str((char*)[userAgent UTF8String]);
    app_config.cfg.user_agent = user_agent;
    
    pjsua_media_config_default(&media_cfg);
    
    /* Set sound device latency */
    if (app_config.capture_lat > 0)
        media_cfg.snd_rec_latency = app_config.capture_lat;
    if (app_config.playback_lat)
        media_cfg.snd_play_latency = app_config.playback_lat;
    
    // Logging
    pjsua_logging_config log_cfg;
    pjsua_logging_config_default(&log_cfg);
    
    if(isDebug){
        [initOptions setObject:[NSNumber numberWithBool:TRUE] forKey:@"debug"];
        log_cfg.level = 5;
        log_cfg.console_level = 4;
        log_cfg.msg_logging = 1;
        log_cfg.cb = nslog;
    }else{
        [initOptions setObject:[NSNumber numberWithBool:FALSE] forKey:@"debug"];
        log_cfg.level = 0;
        log_cfg.console_level = 0;
        log_cfg.msg_logging = 0;
        log_cfg.cb = nslog;
    }
    
    /* Initialize pjsua */
    status = pjsua_init(&app_config.cfg, &log_cfg,
                        &media_cfg);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Init: error in initialising pjsua: error code is [%d]", status]];
        return nil;
    }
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
        if (status != PJ_SUCCESS) {
            [self logDebug:@"Init: ringtone port could not be created"];
            continue;
        }
        status = pjsua_conf_add_port(app_config.pool, tport,
                                     &app_config.tone_slots[i]);
        if (status != PJ_SUCCESS) {
            [self logDebug:@"Init: ringtone port could not be added"];
            continue;
        }
        status = pjmedia_tonegen_play(tport, 1, &app_config.tones[i], 0);
        if (status != PJ_SUCCESS) {
            [self logDebug:@"Init: Set instructions for ringtone port could not be set"];
            continue;
        }
    }
    
    /* Create ringback tones */
    if (app_config.no_tones == PJ_FALSE) {
        unsigned samples_per_frame;
        
        samples_per_frame = app_config.media_cfg.audio_frame_ptime *
        app_config.media_cfg.clock_rate *
        app_config.media_cfg.channel_count / 1000;
    }
    
    
    // add TLS
    pjsua_transport_id transport_id_tcp = -1;
    pjsip_transport_type_e tcp_type = PJSIP_TRANSPORT_TCP6;
        
    status = pjsua_transport_create(tcp_type,
                                    &app_config.tcp_cfg,
                                    &transport_id_tcp);
    if (status != PJ_SUCCESS) {
        [self logDebug:@"Create and start a new SIP transport: TCP6 could not be created"];
    }
    status = pjsua_transport_create(PJSIP_TRANSPORT_TLS6,
                                    &app_config.tcp_cfg,
                                    &transport_id_tcp);
    if (status != PJ_SUCCESS) {
        [self logDebug:@"Create and start a new SIP transport: TLS6 could not be created"];
    }
    status = pjsua_transport_create(PJSIP_TRANSPORT_TCP,
                                    &app_config.tcp_cfg,
                                    &transport_id_tcp);
    if (status != PJ_SUCCESS) {
        [self logDebug:@"Create and start a new SIP transport: TCP could not be created"];
    }
    status = pjsua_transport_create(PJSIP_TRANSPORT_TLS,
                                    &app_config.tcp_cfg,
                                    &transport_id_tcp);
    if (status != PJ_SUCCESS) {
        [self logDebug:@"Create and start a new SIP transport: TLS could not be created"];
    }
    
    /* Set no-sound device for call kit integration */
    pjsua_set_no_snd_dev();
    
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
    
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Create an ringbak port: failed with error code: %d", status]];
    }
    pj_bzero(&tone, sizeof(tone));
    
    for (i=0; i<RINGBACK_CNT; ++i) {
        tone[i].freq1 = RINGBACK_FREQ1;
        tone[i].freq2 = RINGBACK_FREQ2;
        tone[i].on_msec = RINGBACK_ON;
        tone[i].off_msec = RINGBACK_OFF;
    }
    
    tone[RINGBACK_CNT-1].off_msec = RINGBACK_INTERVAL;
    
    status = pjmedia_tonegen_play(ringback_port, RINGBACK_CNT, tone,
                         PJMEDIA_TONEGEN_LOOP);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Init: set instructions on ringbak port failed with error code: %d", status]];
    }
    status = pjsua_conf_add_port(app_config.pool, ringback_port, &ringback_slot);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Init: add ringback port to conference bridge failed with error code: %d", status]];
    }
    status = pjsua_start();
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Init: error in initialising pjsua error code is [%d]", status]];
        return nil;
    }
    
    internetReach = [SEGReachability reachabilityForInternetConnection];
    [internetReach startNotifier];
    
    /* Observe the kReachabilityChangedNotification. When that
    * notification is posted, the method "reachabilityChanged" will be called.
    */
    [[NSNotificationCenter defaultCenter] addObserver: self
    selector: @selector(reachabilityChanged:)
        name: kReachabilityChangedNotification object: nil];
    [pathChecker startNetworkMonitoring];
    
    if ([[SEGReachability reachabilityForLocalWiFi] currentReachabilityStatus] != SEGReachableViaWiFi) {
        pj_str_t codec_id = pj_str("opus");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority opus could not be set error code: %d", status]];
        }
        codec_id = pj_str("pcmu");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-1);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority pcmu could not be set error code: %d", status]];
        }
        codec_id = pj_str("gsm");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-2);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority gsm could not be set, error code: %d", status]];
        }
        codec_id = pj_str("pcma");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-3);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority pcma could not be set, error code: %d", status]];
        }
    }
    else {
        pj_str_t codec_id = pj_str("opus");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority opus could not be set, error code: %d", status]];
        }
        codec_id = pj_str("g722");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-1);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority g722 could not be set, error code: %d", status]];
        }
        codec_id = pj_str("pcma");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-2);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority pcma could not be set, error code: %d", status]];
        }
        codec_id = pj_str("pcmu");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-3);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority pcmu could not be set, error code: %d", status]];
        }
        codec_id = pj_str("gsm");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-4);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority gsm could not be set, error code: %d", status]];
        }
        codec_id = pj_str("speex/8000");
        status = pjsua_codec_set_priority(&codec_id, PJMEDIA_CODEC_PRIO_HIGHEST-5);
        if (status != PJ_SUCCESS) {
            [self logDebug:[NSString stringWithFormat:@"Init: codec priority speex/8000 could not be set, error code: %d", status]];
        }
    }
    
    // Setting acc_id to -1
    acc_id = -1;
    updateOpusBitrate();
    
    return self;
}

void checkBitrate(NSDictionary *options) {
    [initOptions setObject:[NSNumber numberWithUnsignedInt:MAX_AVERAGE_BITRATE] forKey:@"maxAverageBitrate"];
    if ([options objectForKey:@"maxAverageBitrate"] && ![[options valueForKey:@"maxAverageBitrate"] isKindOfClass:[NSString class]] && !NumberIsFraction([options valueForKey:@"maxAverageBitrate"])) {
        unsigned int bitrate = [[options valueForKey:@"maxAverageBitrate"] unsignedIntValue];
        if (bitrate>=MIN_AVERAGE_BITRATE && bitrate<=MAX_AVERAGE_BITRATE) {
            [initOptions setObject:[NSNumber numberWithUnsignedInt:bitrate] forKey:@"maxAverageBitrate"];
        }
    }
}

bool NumberIsFraction(NSNumber* number) {
   double diff = number.doubleValue - number.intValue;
   if (diff>0)
       return YES;
   else
       return NO;
}

void updateOpusBitrate() {
    const unsigned audioCodecInfoSize = 64;
    const pj_str_t OPUS_CODEC = {"opus", 4};
    char *present;
    pjsua_codec_info audioCodecInfo[audioCodecInfoSize];
    unsigned audioCodecCount = audioCodecInfoSize;
    pj_status_t status = pjsua_enum_codecs(audioCodecInfo, &audioCodecCount);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Error getting list of audio codecs"]];
    }
    
    for (NSUInteger i = 0; i < audioCodecCount; i++) {
        pj_str_t codecId = audioCodecInfo[i].codec_id;
        present = pj_stristr(&codecId, &OPUS_CODEC);
        if (present) {
            pjmedia_codec_param param;
            const pjmedia_codec_info *codecInfo;
            pjmedia_codec_opus_config opus_cfg;
            unsigned count = 1;
            
            pjmedia_codec_mgr *endpointMgr = pjmedia_endpt_get_codec_mgr(pjsua_get_pjmedia_endpt());
            pjmedia_codec_mgr_find_codecs_by_id(endpointMgr, &codecId, &count, &codecInfo, NULL);
            pjmedia_codec_mgr_get_default_param(endpointMgr, codecInfo, &param);
            pjmedia_codec_opus_get_config(&opus_cfg);
            // Set max average bit rate
            opus_cfg.bit_rate = [initOptions[@"maxAverageBitrate"] unsignedIntValue];
            pjmedia_codec_opus_set_default_param(&opus_cfg, &param);
        }
    }
}

pj_status_t app_destroy(void);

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

void triggerOnIncomingCallInvalidNotification() {
    [PlivoClientObject onIncomingCallInvalidNotification:curIncomingCall];
}

- (void) updateWithReachability: (SEGReachability *)curReach
{
    SEGNetworkStatus netStatus = [curReach currentReachabilityStatus];
    BOOL connectionRequired = [curReach connectionRequired];
    switch (netStatus) {
        case SEGNotReachable:
            [self logDebug:[NSString stringWithFormat:@"Access Not Available.."]];
            connectionRequired= NO;
            break;
        case SEGReachableViaWiFi:
            [self logDebug:[NSString stringWithFormat:@"Reachable WiFi.."]];
            break;
        case SEGReachableViaWWAN:
            [self logDebug:[NSString stringWithFormat:@"Reachable WWAN.."]];
            break;
    }
    if (connectionRequired) {
        [self logDebug:[NSString stringWithFormat:@"Connection Required"]];
    }
}

/* Called by NWPathMonitor whenever network changes. */
- (void)reachabilityChanged: (NSNotification *)note
{
    NSDictionary* userInfo = note.userInfo;
    if (isLoggedin && [userInfo[@"status"] intValue] == 1) {
        NSDate *currentTime = [NSDate date];
        NSTimeInterval diff = [currentTime timeIntervalSinceDate:lastNetworkChange];
        lastNetworkChange = currentTime;
        if (diff <= 5) {
            return;
        }
        // check if calls are active
        if (outgoingcallobj.count == 0 && incomingcallobj.count == 0) {
            pj_status_t status;
            [self logDebug:[NSString stringWithFormat:@"Network changed. Re-registering..."]];
            //Shutdown transport
            if (the_transport) {
                status = pjsip_transport_shutdown2(the_transport, PJ_TRUE);
                if (status != PJ_SUCCESS) {
                    [self logDebug:[NSString stringWithFormat:@"Unable to shutdown transport"]];
                }
                pjsip_transport_dec_ref(the_transport);
                the_transport = NULL;
            }
            //Send re-register
            status = pjsua_acc_set_registration(acc_id, PJ_TRUE);
            if (status != PJ_SUCCESS) {
                [self logDebug:[NSString stringWithFormat:@"Unable to send re-register"]];
            }
        } else {
            pjsua_call_info call_info;
            pj_status_t call_info_status = pjsua_call_get_info(app_config.pjsip_internal_call_id, &call_info);
            if (call_info_status != PJ_SUCCESS) {
                [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Unable to get call info, error code %d", call_info_status]];
            }
            // network change when call answered
            if (call_info.state == PJSIP_INV_STATE_CONFIRMED) {
                pjsua_ip_change_param param;
                pjsua_ip_change_param_default(&param);
                pjsua_handle_ip_change(&param);
            } else if (call_info.state == PJSIP_INV_STATE_EARLY) {
               [self logDebug:[NSString stringWithFormat:@"Network change detected on ringing state. This could lead to unexpected call behavior."]];
            }
        }
    }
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
        status = pjsua_call_get_info(ids[i], &call_info);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Get pjsip call id: call info could not be fetched, error code %d", status]];
        } else {
            if ([callId isEqual:pjstrToNSStr(call_info.call_id)]) {
                return ids[i];
            }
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
    
    pj_status_t status = pjsua_call_get_info(call_id, &call_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Get call uuid: call info could not be fetched, error code %d", status]];
        return @"";
    }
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

BOOL is_outgoing(pjsua_call_id call_id) {
    NSString *call_uuid_ns = get_call_uuid(call_id);
    for (NSString* string in outgoingcallobj) {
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

void set_outgoing(pjsua_call_id call_id) {
    NSString *call_uuid_ns = get_call_uuid(call_id);
    [outgoingcallobj addObject:call_uuid_ns];
}

PlivoIncoming* plivo_incoming_object_with_extra_headers(PlivoIncoming* call, pjsua_acc_id acc_id, pjsua_call_id call_id, NSDictionary *dictExtHdrs) {
    // Fetching call info, call_info would contain the
    // remote and local contact information, which would
    // be used to initialize the PlivoIncoming object.
    pjsua_call_info call_info;
    pj_status_t status;
    status = pjsua_call_get_info(call_id, &call_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"incoming call: call info could not be fetched, error code: %d", status]];
    }
    pj_str_t remote_contact = call_info.remote_info;
    pj_str_t local_contact = call_info.local_contact;
    
    const char *remoteContact = pj_strbuf(&remote_contact);
    const char *localContact = pj_strbuf(&local_contact);
    
    NSString* remoteContact_ns = [NSString stringWithUTF8String:remoteContact];
    NSString* localContact_ns = [NSString stringWithUTF8String:localContact];
    
    [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"incoming call: call info callerId %@", remoteContact_ns]];
    
    if (!call) {
        call = [[PlivoIncoming alloc] init];
    }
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
    return plivo_incoming_object_with_extra_headers(nil, acc_id, call_id, extHdrs);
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
    app_config.pjsip_internal_call_id = call_id;
    
    BOOL incomingcall = is_incoming(call_id);
    pj_status_t status = pjsua_call_get_info(call_id, &call_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call state, call info could not be fetched, error code %d", status]];
    }
    pjsua_acc_id acc_id = call_info.acc_id;
    
    if (call_info.role != PJSIP_ROLE_UAC) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Incoming Call: status Id is: %d",call_info.last_status]];
        
        // Send out all incoming notifications
        // Check if the state is disconnected and the last status code, in
        // this case, incoming reject event will be sent
        if (call_info.state == PJSIP_INV_STATE_EARLY) {
            stats_config.postDialDelayEndTime = [UtilClass getCurrentTimeInMilliSeconds];
            stats_config.call_progress_time = [UtilClass getCurrentTimeInMilliSeconds];
        }
        
        if (call_info.state == PJSIP_INV_STATE_CONNECTING) {
            stats_config.answer_time = [UtilClass getCurrentTimeInMilliSeconds];
        }
        
        if(call_info.state == PJSIP_INV_STATE_CONFIRMED && call_info.last_status == 200) {
            stats_config.call_confirmed_time = [UtilClass getCurrentTimeInMilliSeconds];
            [PlivoClientObject onIncomingCallAnsweredNotification:curIncomingCall];
            [PlivoClientObject sendCallAnsweredStats:call_id:INCOMING_ANSWERED_INFO:true];
        }
        
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && (call_info.last_status == 487 || call_info.last_status == 486)) {
            // Send incoming reject
            PlivoIncoming *incoming = plivo_incoming_object(acc_id, call_id);
            stats_config.hangup_time = [UtilClass getCurrentTimeInMilliSeconds];
            if(incomingcall) {
            [PlivoClientObject updateLastCallUUID];
            [PlivoClientObject onIncomingCallRejectedNotification:incoming];
            [PlivoClientObject sendCallSummaryStats:call_id:true];
            stats_config.x_call_uuid = [NSNull null];
            }
        }
        
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && (call_info.last_status == 408)) {
            PlivoIncoming *incoming = plivo_incoming_object(acc_id, call_id);
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Incoming Call: call is invalid  status is: %d", call_info.last_status]];
            [PlivoClientObject onIncomingCallInvalidNotification:incoming];
        }
        
        if(call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 200) {
            // Send incoming hangup
            PlivoIncoming *incoming = plivo_incoming_object(acc_id, call_id);
            stats_config.hangup_time = [UtilClass getCurrentTimeInMilliSeconds];
            [PlivoClientObject updateLastCallUUID];
            [PlivoClientObject onIncomingCallHangupNotification:incoming];
            [PlivoClientObject sendCallSummaryStats:call_id:true];
            stats_config.x_call_uuid = [NSNull null];
        }
    }
    else {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Outgoing Call: status Id is: %d",call_info.last_status]];
        
        // Call is starting
        if (call_info.state == PJSIP_INV_STATE_CALLING) {
            // stores outgoing call id for every call
            set_outgoing(call_id);
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Dialing;
            stats_config.call_initiation_time = [UtilClass getCurrentTimeInMilliSeconds];
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [PlivoClientObject onOutgoingCallNotification:outgoing];
        }
        
        if (call_info.state == PJSIP_INV_STATE_EARLY) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Ringing;
            stats_config.postDialDelayEndTime = [UtilClass getCurrentTimeInMilliSeconds];
            stats_config.ring_start_time = [UtilClass getCurrentTimeInMilliSeconds];
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [PlivoClientObject onOutgoingCallRingingNotification:outgoing];
            [PlivoClientObject getXCallUUID:e->body.tsx_state.src.rdata->msg_info.msg];
        }
        
        if (call_info.state == PJSIP_INV_STATE_CONNECTING) {
            if(!stats_config.postDialDelayEndTime) {
                stats_config.postDialDelayEndTime = [UtilClass getCurrentTimeInMilliSeconds];
            }
            stats_config.answer_time = [UtilClass getCurrentTimeInMilliSeconds];
            [PlivoClientObject getXCallUUID:e->body.tsx_state.src.rdata->msg_info.msg];
        }
        
        // Notify the outbound call being answered.
        if (call_info.state == PJSIP_INV_STATE_CONFIRMED) {
            BOOL outgoingcall = is_outgoing(call_id);
            if (!outgoingcall) {
                set_outgoing(call_id);
            }
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Ongoing;
            stats_config.call_confirmed_time = [UtilClass getCurrentTimeInMilliSeconds];
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [PlivoClientObject onOutgoingCallAnsweredNotification:outgoing];
            [PlivoClientObject sendCallAnsweredStats:call_id:OUTGOING_ANSWERED_INFO:false];
        }
        
        // Call canceled or timeout from the other side before answering
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && (call_info.last_status >= 480 && call_info.last_status <= 489)) {
            PlivoOutgoing *outgoing = curOutCall;
            stats_config.hangup_time = [UtilClass getCurrentTimeInMilliSeconds];
            outgoing.state = Terminated;
            
            if(call_info.last_status == 486) {
                [PlivoClientObject getXCallUUID:e->body.tsx_state.src.rdata->msg_info.msg];
            }
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Outgoing Call: call is rejected  status is: %d", call_info.last_status]];
            [PlivoClientObject updateLastCallUUID];
            [PlivoClientObject onOutgoingCallRejectedNotification:outgoing];
            [PlivoClientObject sendCallSummaryStats:call_id:false];
            stats_config.x_call_uuid = [NSNull null];
        }
        
        // Check if the number is invalid
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && (call_info.last_status == 404 || call_info.last_status == 408)) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
                
            }
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Outgoing Call: call is invalid  status is: %d", call_info.last_status]];
            [PlivoClientObject onOutgoingCallInvalidNotification:outgoing];
        }
        
        // Check if the number is invalid
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 503) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Outgoing Call: call is invalid  status is: %d", call_info.last_status]];
            [PlivoClientObject onOutgoingCallInvalidNotification:outgoing];
        }
        
        // Call disconnected after answering
        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 200) {
            PlivoOutgoing *outgoing = curOutCall;
            outgoing.state = Terminated;
            stats_config.hangup_time = [UtilClass getCurrentTimeInMilliSeconds];
            
            if(pjstrToNSStr(call_info.call_id))
            {
                outgoing.callId = pjstrToNSStr(call_info.call_id);
            }
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Outgoing Call: call is hangup  status is: %d", call_info.last_status]];
            [PlivoClientObject updateLastCallUUID];
            [PlivoClientObject onOutgoingCallHangupNotification:outgoing];
            [PlivoClientObject sendCallSummaryStats:call_id:false];
            stats_config.x_call_uuid = [NSNull null];
        }
    }
}

static BOOL isExtHdr(NSString *line)
{
    if (![[line uppercaseString] hasPrefix:@"X-PH"]) {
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
       
        if(it->vptr) {
            len = it->vptr->print_on(it, buf, max_len);
            buf[len] = '\0';
            line = [NSString stringWithCString:buf encoding:NSASCIIStringEncoding];
            if (isExtHdr(line) == YES) {
                NSString *name = getExtHdrName(line);
                NSString *val = getExtHdrVal(line);
                [mutableDict setObject:val forKey:name];
            }
            it = it->next;
            
        }
    }
    NSDictionary *extHdrsDict = [mutableDict copy];
    return extHdrsDict;
}

/**
 * Handler when there is incoming call.
 */
static void on_incoming_call(pjsua_acc_id acc_id, pjsua_call_id call_id, pjsip_rx_data *rdata) {
    [UtilClass setInviteFlag:YES];
    
    NSDictionary *dicExtHdrs = getIncExtHdr(rdata);
    PlivoIncoming* incoming = plivo_incoming_object_with_extra_headers(curIncomingCall, acc_id, call_id, dicExtHdrs);
    incoming.state = Ringing;
    
    // Reject the call when we already have active ongoing call
    if((incomingcallobj != nil && incomingcallobj.count > 0) || (outgoingcallobj != nil && outgoingcallobj.count > 0)) {
        pj_status_t status = pjsua_call_answer(call_id, 486, NULL, NULL);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Error in rejecting call: answering with 486 failed, error code is [%d]", status]];
        }
        return;
    }
    stats_config.call_initiation_time = [UtilClass getCurrentTimeInMilliSeconds];
    [PlivoClientObject getXCallUUID:rdata->msg_info.msg];
    
    // Adding call_id to incomingcallobj if not present. This is used so we don't
    // send multiple notifications for the same SIP call UUID
    set_incoming(call_id);
    if(!isInvalidInvite && isSipToSipInvite) {
        [UtilClass setAnswerFlag:NO];
        [UtilClass setRejectFlag:NO];
        [PlivoClientObject onIncomingCallNotification:incoming];
    }
    pj_status_t status = pjsua_call_answer(call_id, 180, NULL, NULL);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Error in sending 180 ringing message: error code is [%d]", status]];
    }
    
    if(isInvalidInvite) {
        isInvalidInvite = NO;
        [curIncomingCall reject];
        return;
    }
    
    if([UtilClass getAnswerFlag] && [UtilClass getRejectFlag]) {
        [curIncomingCall reject];
    }
    else if([UtilClass getAnswerFlag]) {
        [curIncomingCall answer];
    }
    else if([UtilClass getRejectFlag]) {
        [curIncomingCall reject];
    }
    isSipToSipInvite = YES;
}

/*
 * Callback on media state changed event.
 * The action may connect the call to sound device, to file, or
 * to loop the call.
 */
static void on_call_media_state(pjsua_call_id call_id) {
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(call_id, &call_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call media state, call info could not be fetched, error code %d", status]];
    }
    // Connecting audio here
    
    if (call_info.media_status == PJSUA_CALL_MEDIA_ACTIVE) {
        status = pjsua_conf_connect(call_info.conf_slot, 0);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call media state, conf connect first, error code %d", status]];
        }
        status = pjsua_conf_connect(0, call_info.conf_slot);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call media state, conf connect second, error code %d", status]];
        }
    }
}

/*
 * DTMF callback.
 */
static void call_on_dtmf_callback(pjsua_call_id call_id, int dtmf) {
    pjsua_call_info call_info;
    pj_status_t status = pjsua_call_get_info(call_id, &call_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"dtmf callback, call info could not be fetched, error code %d", status]];
    }
    // Since we receive the dtmf as the ASCII character, converting it
    // to integer by substracting 48.
    dtmf = dtmf - 48;
    NSString* digit = [NSString stringWithFormat:@"%d", dtmf];
    [PlivoClientObject onIncomingDigitNotification:digit];
}

/*
* Handler when registration started.
*/
static void on_reg_started2(pjsua_acc_id acc_id, pjsua_reg_info *info)
{
    pjsip_regc_info regc_info;
    pjsip_regc_get_info(info->regc, &regc_info);
    
   if (the_transport != regc_info.transport) {
       if (the_transport) {
           pjsip_transport_dec_ref(the_transport);
           the_transport = NULL;
       }
       /* Save transport instance so that we can close it later when
        * new IP address is detected.
        */
       the_transport = regc_info.transport;
       pjsip_transport_add_ref(the_transport);
    }
}

/*
 * Handler when registration status has changed.
 */
static void on_reg_state2(pjsua_acc_id acc_id, pjsua_reg_info *info) {
    
    pjsua_acc_info acc_info;
    pj_status_t status = pjsua_acc_get_info(acc_id, &acc_info);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Registration state: error in getting account info, error code %d", status]];
    }
    
    // Send success notification only if we receive a 200 OK
    // TODO: Filter for more status message and return appropriately
    
    struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
    
    if (acc_info.status == PJSIP_SC_OK){
        
        bool login_data_sent = userdata->on_login_notification_sent;
        bool unregistered = userdata->unregistered;
        
        if (login_data_sent == false) {
            
            userdata->on_login_notification_sent = true;
            userdata->registered = true;
            
            // Setting user data OnLogin notification sent to true for the account.
            status = pjsua_acc_set_user_data(acc_id, userdata);
            if (status != PJ_SUCCESS) {
                [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Registration state: error in setting account info, error code %d", status]];
            }
            
            //Added by Siva on 29th Jan
            struct pjsip_regc_cbparam *rp = info->cbparam;
            the_transport = rp->rdata->tp_info.transport;
//            NSLog(@"transport called %s",the_transport->factory->type_name);
            
            if (the_transport->factory->type & PJSIP_TRANSPORT_IPV6)
            {
                pjsua_var.acc[0].cfg.ipv6_media_use = PJSUA_IPV6_ENABLED;
            }
            isLoggedin = true;
            [PlivoClientObject onLoginNotification];
            
        } else if (login_data_sent == true && unregistered == true) {
            
            status = pjsua_acc_del(acc_id);
            if (status != PJ_SUCCESS) {
                [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Registration state: error in logging out, error code %d", status]];
                return;
            }
            [PlivoClientObject onLogoutNotification];
        }
    } else {
        if (!isLoggedin) {
            NSError *error = [UtilClass errorWithMessage:pjstrToNSStr(acc_info.status_text) code:acc_info.status];
            [PlivoClientObject onLoginFailedNotificationWithError:error];
        } else {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Registration state: error in loggin in, code %u, status %@", acc_info.status, pjstrToNSStr(acc_info.status_text)]];
        }
        //408, 400, 502, 503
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
            if (app_config.avi[i].slot != PJSUA_INVALID_ID) {
                status = pjsua_conf_remove_port(app_config.avi[i].slot);
                if (status != PJ_SUCCESS) {
                    [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in removing port %d, error code %d", app_config.avi[i].slot, status]];
                }
            }
    }
    
    /* Close ringback port */
    if (app_config.ringback_port &&
        app_config.ringback_slot != PJSUA_INVALID_ID)
    {
        status = pjsua_conf_remove_port(app_config.ringback_slot);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in removing ringback port %d, error code %d", app_config.ringback_slot, status]];
        }
        app_config.ringback_slot = PJSUA_INVALID_ID;
        status = pjmedia_port_destroy(app_config.ringback_port);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in destroying ringback port %d, error code %d", app_config.ringback_slot, status]];
        }
        app_config.ringback_port = NULL;
    }
    
    /* Close ring port */
    if (app_config.ring_port && app_config.ring_slot != PJSUA_INVALID_ID) {
        status = pjsua_conf_remove_port(app_config.ring_slot);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in removing ring port %d, error code %d", app_config.ring_slot, status]];
        }
        app_config.ring_slot = PJSUA_INVALID_ID;
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in destroying ring port %d, error code %d", app_config.ring_slot, status]];
        }
        app_config.ring_port = NULL;
    }
    
    /* Close tone generators */
    for (i=0; i<app_config.tone_count; ++i) {
        status = pjsua_conf_remove_port(app_config.tone_slots[i]);
        if (status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in removing tone generators port %d, error code %d", app_config.tone_slots[i], status]];
        }    }
    
    if (app_config.pool) {
        pj_pool_release(app_config.pool);
        app_config.pool = NULL;
    }
    
    status = pjsua_destroy();
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"app destroy, Error in destroying pjsua, error code %d", status]];
    }
    pj_bzero(&app_config, sizeof(app_config));
    
    return status;
}

- (void)configureAudioDevice{
    // Configure the audio session
    AVAudioSession *sessionInstance = [AVAudioSession sharedInstance];
    
    // we are going to play and record so we pick that category
    NSError *error = nil;
    [sessionInstance setCategory:AVAudioSessionCategoryPlayAndRecord error:&error];
    
    // set the mode to voice chat
    [sessionInstance setMode:AVAudioSessionModeVoiceChat error:&error];

}

- (void)startAudioDevice{
    pj_status_t status;
    status = pjsua_set_snd_dev(PJMEDIA_AUD_DEFAULT_CAPTURE_DEV,
                               PJMEDIA_AUD_DEFAULT_PLAYBACK_DEV);
    if (status != PJ_SUCCESS)
    [self logDebug:@"Failure in enabling sound device"];
    
}

- (void)stopAudioDevice{
    /* Set no-sound device for call kit integration */
    pjsua_set_no_snd_dev();
}


- (void)relayVoipPushNotification:(NSDictionary *)pushinfo{
    
    NSDictionary* dic = [pushinfo objectForKey:@"aps"];
    if (dic == nil)
        return;
    
    NSString* label = [dic objectForKey:@"label"];
    NSString* index = [dic objectForKey:@"index"];
    NSString* registrar = [dic objectForKey:@"registrar"];
    NSString* from = [dic objectForKey:@"callerID"];
    from = [from stringByReplacingOccurrencesOfString:@" " withString:@"+"];
    [self logDebug:[NSString stringWithFormat:@"callerID from push %@", from]];
    
    NSMutableDictionary *extraHeaders = [[NSMutableDictionary alloc]init];
    NSString* extraHeaderString = [dic objectForKey:@"extraHeaders"];
    if ([extraHeaderString length] != 0) {
        NSArray *extraHeaderArray = [extraHeaderString componentsSeparatedByString:@"&"];
        for (NSString *eachHeader in extraHeaderArray) {
            NSRange range = [eachHeader rangeOfString:@":"];
            [extraHeaders setObject:[eachHeader substringFromIndex:range.location] forKey:[eachHeader substringToIndex:range.location]];
        }
    }
    
    pjsua_acc_config acc_cfg;
    struct pjsip_generic_string_hdr LabelHeader,IndexHeader;
    pj_str_t name = pj_str("X-Label");
    pj_str_t value = pj_str((char*)[label UTF8String]);
    pjsip_generic_string_hdr_init2(&LabelHeader, &name, &value);
    
    pj_str_t name1 = pj_str("X-Index");
    pj_str_t value1 = pj_str((char*)[index UTF8String]);
    pjsip_generic_string_hdr_init2(&IndexHeader, &name1, &value1);
    
    pj_status_t status = pjsua_acc_get_config(acc_id, app_config.pool,&acc_cfg);
    /* remove old X-Label and X-Index from the reg_hdr_list */
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in relayVoipPush: account get information failed: error code: %d", status]];
    }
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
    
    NSString* proxy = [NSString stringWithFormat:@"sip:%@;transport=tls", registrar];
    
   
    pj_str_t pjProxy = pj_str((char*)[proxy UTF8String]);
    
    acc_cfg.proxy_cnt = 0;
    acc_cfg.reg_retry_interval = 0;
    pj_strdup_with_null(app_config.pool, &acc_cfg.proxy[acc_cfg.proxy_cnt++], &pjProxy);
    
    status = pjsua_acc_modify(acc_id, &acc_cfg);
    if (status != PJ_SUCCESS)
        PJ_PERROR(1,(THIS_FILE, status, "Error in relayVoipPush: error modifying account %d",current_acc));
    
    pj_str_t remote_contact = pj_str((char*)[from UTF8String]);
    
    const char *remoteContact = pj_strbuf(&remote_contact);
    
    NSString* remoteContact_ns = [NSString stringWithUTF8String:remoteContact];
    
    PlivoIncoming* incoming = [[PlivoIncoming alloc] init];
    incoming.accId = acc_id;
    incoming.fromContact = remoteContact_ns;
    
    pjsip_uri *parsed_uri = pjsip_parse_uri(app_config.pool, (char*)remoteContact,pj_strlen(&remote_contact), 0);

    pjsip_sip_uri *uri = (pjsip_sip_uri *) pjsip_uri_get_uri(parsed_uri);

    NSString* remoteUser_ns = [NSString stringWithUTF8String:pj_strbuf(&uri->user)];

    NSString* remoteUser = [remoteUser_ns substringToIndex:uri->user.slen];
    
    incoming.fromUser = remoteUser;
    incoming.extraHeaders = [NSDictionary dictionaryWithDictionary:extraHeaders];

    [PlivoClientObject onIncomingCallNotification:incoming];
    curIncomingCall = incoming;
    [UtilClass setAnswerFlag:NO];
    [UtilClass setRejectFlag:NO];
    [UtilClass setInviteFlag:NO];
    isInvalidInvite = NO;
    isSipToSipInvite = NO;
    ringTimer = [NSTimer timerWithTimeInterval:RING_INVITE_CHECK_INTERVAL target:self selector:@selector(checkRingIncomingInviteTimer:) userInfo:nil repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:ringTimer forMode:NSDefaultRunLoopMode];
    [self logDebug:[NSString stringWithFormat:@"Invite timer started in ringing state"]];
}

- (void) checkRingIncomingInviteTimer:(NSTimer*)timer {
    [self logDebug:[NSString stringWithFormat:@"Checking Incoming Invite in ringing state"]];
    if (![UtilClass getInviteFlag]) {
        [self logDebug:[NSString stringWithFormat:@"Invite did not come after %f seconds in ringing state", RING_INVITE_CHECK_INTERVAL]];
        [PlivoClientObject onIncomingCallInvalidNotification:curIncomingCall];
    }
    ringTimer = nil;
}

- (void)registerToken:(NSData*)token
{
    const unsigned *tokenBytes = [token bytes];
    NSString *hexToken = [NSString stringWithFormat:@"%08x%08x%08x%08x%08x%08x%08x%08x",
                          ntohl(tokenBytes[0]), ntohl(tokenBytes[1]), ntohl(tokenBytes[2]),
                          ntohl(tokenBytes[3]), ntohl(tokenBytes[4]), ntohl(tokenBytes[5]),
                          ntohl(tokenBytes[6]), ntohl(tokenBytes[7])];
    
    pjsua_acc_config acc_cfg;
    struct pjsip_generic_string_hdr CustomHeader, Ipv6Header;
    
    char buffer[2048];
    
    pj_str_t contactparam;
    
    pj_bzero(buffer,sizeof(buffer));
    contactparam.ptr = buffer;
    
    pj_str_t name = pj_str("AppleToken");
    pj_str_t value = pj_str((char*)[hexToken UTF8String]);
    pjsip_generic_string_hdr_init2(&CustomHeader, &name, &value);
    
    pj_str_t ipv6Key = pj_str("X-PlivoIOSSDK");
    pj_str_t ipv6Value = pj_str("True");
    pjsip_generic_string_hdr_init2(&Ipv6Header, &ipv6Key, &ipv6Value);

    pj_status_t status = pjsua_acc_get_config(acc_id, app_config.pool,&acc_cfg);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"Error in registering token: account get information failed: error code: %d", status]];
    }
    pj_list_push_back(&acc_cfg.reg_hdr_list, &CustomHeader);
    
    pj_strcpy2(&contactparam,";app_id=");
    pj_strcat (&contactparam,&value);
    
    acc_cfg.reg_retry_interval = 0;
    acc_cfg.contact_uri_params = contactparam;
    
    status = pjsua_acc_modify(acc_id, &acc_cfg);
    if (status != PJ_SUCCESS)
        PJ_PERROR(1,(THIS_FILE, status, "Error in registering token: error modifying account %d",current_acc));
    
}

- (void)login:(NSString *)username AndPassword:(NSString *)password RegTimeout:(int)regTimeout
{
    /* Check registration timeout */
    if (regTimeout < 120 || regTimeout > 86400) {
        NSError *error = [UtilClass errorWithMessage:@"Invalid Registration Timeout" code:292];
        [self logDebug:(@"Allowed values of regTimeout should be in between 120 and 86400 seconds only")];
        [PlivoClientObject onLoginFailedNotificationWithError:error];
        return;
    }
    registrationTimeout = regTimeout;
    [PlivoClientObject login:username AndPassword:password DeviceToken:[@"" dataUsingEncoding:NSUTF8StringEncoding]];
}

- (void)login:(NSString *)username AndPassword:(NSString *)password
{
    
    [PlivoClientObject login:username AndPassword:password DeviceToken:[@"" dataUsingEncoding:NSUTF8StringEncoding]];
}

- (void)login:(NSString *)username AndPassword:(NSString *)password DeviceToken:(NSData*)token
{
    
    [PlivoClientObject login:username AndPassword:password DeviceToken:token CertificateId:@""];
}

- (void)login:(NSString *)username AndPassword:(NSString *)password DeviceToken:(NSData*)token CertificateId:(NSString *)certificateId
{
    NSString *deviceToken =[[NSString alloc] initWithData:token encoding:NSUTF8StringEncoding];
    if (![deviceToken  isEqual: @""]) {
        const unsigned *tokenBytes = [token bytes];
        deviceToken = [NSString stringWithFormat:@"%08x%08x%08x%08x%08x%08x%08x%08x",
                                 ntohl(tokenBytes[0]), ntohl(tokenBytes[1]), ntohl(tokenBytes[2]),
                                 ntohl(tokenBytes[3]), ntohl(tokenBytes[4]), ntohl(tokenBytes[5]),
                                 ntohl(tokenBytes[6]), ntohl(tokenBytes[7])];
        [self logDebug:[NSString stringWithFormat:@"Device Token: %@", deviceToken]];
    }
    /* Check for network availability */
    if (![UtilClass isNetworkAvailable]) {
        NSError *error = [UtilClass errorWithMessage:@"Network unreachable" code:289];
        [PlivoClientObject onLoginFailedNotificationWithError:error];
        return;
    }
    
    if (acc_id > -1 && acc_id) {
        if (pjsua_acc_get_user_data(acc_id) != NULL) {
            struct plivo_endpoint_user_data *pjsip_userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
            if (pjsip_userdata->registered == true) {
                [self logDebug:@"Login: Endpoint already registered, returning blank"];
                return;
            }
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
    
    char *acc_cfg_id;
    
    if ([username rangeOfString:kENDPOINTURL].location == NSNotFound) {
        acc_cfg_id =  (char*)[[NSString stringWithFormat:@"sip:%@%@;transport=tls", username,kENDPOINTURL] UTF8String];
    } else {
        acc_cfg_id =  (char*)[[NSString stringWithFormat:@"%@;transport=tls", username] UTF8String];
        user = [self getUsernameFromSipEndpoint:username];
    }
    
    size_t len = strlen(user);
    
    if(len <= MAX_ENDPOINT_LENGTH)
    {
        
        acc_cfg.id = pj_str(acc_cfg_id);
        
        // This is the URL to be put in the request URI for the registration, and will look something like
        // "sip:serviceprovider". This field should be specified if registration is desired. If the value is empty, no
        // account registration will be performed.
        acc_cfg.reg_uri = [UtilClass NSStringtoPJString:[NSString stringWithFormat:@"sip:%@;transport=tls",kREGURI]];
        
        
        // Number of credentials in the credential array.
        acc_cfg.cred_count = 1;
        
        acc_cfg.cred_info[0].scheme = pj_str("Digest");
        acc_cfg.cred_info[0].realm = pj_str("*");
        acc_cfg.cred_info[0].username = pj_str(user);
        acc_cfg.cred_info[0].data_type = 0;
        acc_cfg.cred_info[0].data = pj_str(pass);
        acc_cfg.proxy[acc_cfg.proxy_cnt++] = [UtilClass NSStringtoPJString:[NSString stringWithFormat:@"sip:%@;transport=tls",kREGURI]];
        
        acc_cfg.use_srtp = PJMEDIA_SRTP_MANDATORY;
        acc_cfg.srtp_secure_signaling = 1;
       
        //Registering device token
        if ( [[deviceToken stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] length] != 0 ) {
            
            [self logDebug:@"Registering with deviceToken"];
            
            char buffer[2048];
            char buffer2[2048];
            
            pj_str_t contactparam;
            pj_str_t contactparam2;
            
            pj_bzero(buffer,sizeof(buffer));
            contactparam.ptr = buffer;
            
            pj_bzero(buffer2,sizeof(buffer2));
            contactparam2.ptr = buffer2;
            
            pj_str_t value = pj_str((char*)[deviceToken UTF8String]);
            
            pj_strcpy2(&contactparam,";app_id=");
            pj_strcat (&contactparam,&value);
            
            if ([certificateId length] != 0) {
                pj_str_t certidvalue = pj_str((char*)[certificateId UTF8String]);
                
                pj_strcpy2(&contactparam2,";certid=");
                pj_strcat (&contactparam2,&certidvalue);
                
                pj_strcat (&contactparam,&contactparam2);
            }
            
            acc_cfg.contact_uri_params = contactparam;
        }
        
        /*
         increase registration timeout to 700. We choose this value because setKeepAliveTimeoutHandler
         min period is 600 seconds*/
        acc_cfg.reg_timeout = registrationTimeout;
        acc_cfg.ka_interval = 0;
        
        if (acc_id > 0) {
            status = pjsua_acc_del(acc_id-1);
            if (status != PJ_SUCCESS) {
                [self logDebug:[NSString stringWithFormat:@"unregistration failed for account id %d status: %d", acc_id, status]];
            }
        }
        
        status = pjsua_verify_sip_url(acc_cfg.id.ptr);
        if (status != PJ_SUCCESS) {
            NSError *error = [UtilClass errorWithMessage:@"Invalid Account Identity" code:290];
            [PlivoClientObject onLoginFailedNotificationWithError:error];
            return;
        }
        
        status = pjsua_acc_add(&acc_cfg, PJ_TRUE, &acc_id);
        if (status == PJ_SUCCESS) {
            
            struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pj_pool_alloc(app_config.pool, sizeof(struct plivo_endpoint_user_data));
            
            userdata->on_login_notification_sent = false;
            userdata->registered = false;
            userdata->unregistered = false;
            
            status = pjsua_acc_set_user_data(acc_id, (void *)userdata);
            if (status != PJ_SUCCESS) {
                [self logDebug:[NSString stringWithFormat:@"set arbitrary data for account %d status: %d", acc_id, status]];
            }
            state = Registered;
        }else
        {
            NSError *error = [UtilClass errorWithMessage:@"Invalid Account Identity" code:290];
            [PlivoClientObject onLoginFailedNotificationWithError:error];
        }
        stats_config.username = username;
        stats_config.password = password;
        [self logDebug:@"Getting callstats key"];
        [PlivoClientObject GetCallStatsKey:password];
    }else{
        NSError *error = [UtilClass errorWithMessage:@"SIP username is invalid" code:291];
        [PlivoClientObject onLoginFailedNotificationWithError:error];
    }
    
}

- (void)keepAlive
{
    pj_status_t status = pjsua_acc_set_registration(acc_id, PJ_TRUE);
    if (status != PJ_SUCCESS) {
        [self logDebug:[NSString stringWithFormat:@"account set registration failed: error code: %d", status]];
    }
}

- (void)logout
{
    
    if (pjsua_acc_get_count()) {
        
        /* Account deletion */
        if (!pjsua_acc_is_valid(acc_id)) {
            
            [self logDebug:[NSString stringWithFormat:@"Invalid Account-ID for deletion: %d", accId]];
            return;
            
        } else {
            
            pj_status_t status;
            struct plivo_endpoint_user_data *userdata = (struct plivo_endpoint_user_data *)pjsua_acc_get_user_data(acc_id);
            userdata->unregistered = true;
            userdata->registered = false;
            pjsua_acc_set_user_data(acc_id, userdata);
            
            status = pjsua_acc_set_registration(acc_id, PJ_FALSE);
            if (status == PJ_SUCCESS) {
                state = UnRegistered;
                isLoggedin = false;
            } else {
                [self logDebug:[NSString stringWithFormat:@"unable to logout for account id: %d status: %d", accId, status]];
            }
        }
        
    }else{
        
        [self logDebug:@"User not logged in"];
        return;
        
    }
    
}

- (PlivoOutgoing*)createOutgoingCall {
    
    if(pjsua_acc_is_valid(acc_id))
    {
        PlivoOutgoing* call = [[PlivoOutgoing alloc] init];
        call.accId = acc_id;
        curOutCall = call;
        return call;
        
    }else
    {
        return nil;
    }
}

/**
 * log debug message to console.
 */
- (void)logDebug:(NSString *)msg
{
    [UtilClass logDebug:CLASSFILENAME message:msg];
}

/* Notification functions to call delegate */

- (void)onLoginNotification {
    [self logDebug:@"onLogin"];
    if ([self.delegate respondsToSelector: @selector(onLogin)]) {
        [delegate onLogin];
    }
}

- (void)onLoginFailedNotificationWithError:(NSError *)error {
    [self logDebug:[NSString stringWithFormat:@"onLoginFailedWithError %ld: %@", (long)error.code, error.localizedDescription]];
    if ([self.delegate respondsToSelector: @selector(onLoginFailedWithError:)]) {
        [delegate onLoginFailedWithError:error];
    } else if ([self.delegate respondsToSelector: @selector(onLoginFailed)]) {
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

- (void)onIncomingCallAnsweredNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCallAnswered"];
    if ([self.delegate respondsToSelector: @selector(onIncomingCallAnswered:)]) {
        [delegate onIncomingCallAnswered:incoming];
    }
}

- (void)onIncomingCallRejectedNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCallRejected"];
    [incomingcallobj removeAllObjects];
    if ([self.delegate respondsToSelector: @selector(onIncomingCallRejected:)]) {
        [delegate onIncomingCallRejected:incoming];
    }
}

- (void)onIncomingCallInvalidNotification:(PlivoIncoming *)incoming {
    isInvalidInvite = YES;
    [self logDebug:@"onIncomingCallInvalid"];
    [incomingcallobj removeAllObjects];
    if ([self.delegate respondsToSelector: @selector(onIncomingCallInvalid:)]) {
        [delegate onIncomingCallInvalid:incoming];
    }
    if(statsTimer != nil) {
        [statsTimer invalidate];
    }
    if(audioTimer != nil) {
        [audioTimer invalidate];
    }
}

- (void)onIncomingCallHangupNotification:(PlivoIncoming*)incoming {
    [self logDebug:@"onIncomingCallHangup"];
    [incomingcallobj removeAllObjects];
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
    [outgoingcallobj removeAllObjects];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallRejected:)]) {
        [delegate onOutgoingCallRejected:outgoing];
    }
}

- (void)onOutgoingCallInvalidNotification:(PlivoOutgoing *)outgoing {
    [self logDebug:@"onOutgoingCallInvalid"];
    [outgoingcallobj removeAllObjects];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallInvalid:)]) {
        [delegate onOutgoingCallInvalid:outgoing];
    }
    if(statsTimer != nil) {
        [statsTimer invalidate];
    }
    if(audioTimer != nil) {
        [audioTimer invalidate];
    }
}

- (void)onOutgoingCallHangupNotification:(PlivoOutgoing*)outgoing {
    [self logDebug:@"onOutgoingCallHangup"];
    [outgoingcallobj removeAllObjects];
    if ([self.delegate respondsToSelector: @selector(onOutgoingCallHangup:)]) {
        [delegate onOutgoingCallHangup:outgoing];
    }
}

//Feedback Notification
- (void)onSubmitCallQualityFeedbackSuccess:(int)statusCode {
    [self logDebug:@"Successfully uploaded the feedback"];
    if ([self.delegate respondsToSelector: @selector(onFeedbackSuccess:)]) {
        [delegate onFeedbackSuccess:statusCode];
    }
}

- (void)onSubmitCallQualityFeedbackFailure:(NSError *)error{
    [self logDebug:@"Failure while uploading the feedback"];
    if ([self.delegate respondsToSelector: @selector(onFeedbackFailure:)]) {
        [delegate onFeedbackFailure:error];
    }
}

- (void)onSubmitCallQualityFeedbackValidationError:(NSString *) validationErrorMessage{
    [self logDebug:@"Validation error while uploading the feedback"];
    if ([self.delegate respondsToSelector: @selector(onFeedbackValidationError:)]) {
        [delegate onFeedbackValidationError:validationErrorMessage];
    }
}

//Media Metrics Notification
+ (void)emitMediaMetrics:(NSString *)group :(NSString *)level :(NSString *)type :(float)value :(BOOL)active :(NSString *)desc :(NSString *)stream {
    NSDictionary *msgTemplate = @{ @"group": group, @"level": level, @"type": type, @"value": @(value), @"active": @(active), @"desc": desc, @"stream": stream,};
    [PlivoClientObject sendMediaMetrics:msgTemplate];
}

- (void)sendMediaMetrics:(NSDictionary*)msgTemplate {
    if ([self.delegate respondsToSelector: @selector(mediaMetrics:)]) {
        [delegate mediaMetrics:msgTemplate];
    }
}


// Call Stats methods
- (void) sendCallAnsweredStats:(pjsua_call_id)call_id :(NSString*)callInfo :(BOOL)isIncoming {
    if((![initOptions[@"enableTracking"] boolValue]) && ([stats_config.stats_key isKindOfClass:[NSNull class]])) {
        return;
    }
    NSString *call_uuid_ns;
    if(isIncoming) {
        NSUUID *uuid = [NSUUID UUID];
        call_uuid_ns = [uuid UUIDString];
        call_uuid_ns = [call_uuid_ns lowercaseString];
    } else {
        call_uuid_ns = get_call_uuid(call_id);
    }
    stats_config.call_uuid = call_uuid_ns;
    stats_config.msg = CALL_ANSWERED_MSG;
    stats_config.info = callInfo;
    NSMutableDictionary *statsDict = [RtpStats getInitialStats:true];
    statsDict[@"info"] = stats_config.info;
    statsDict[@"setupOptions"] = initOptions;
    
    if ([stats_config.stats_key isKindOfClass:[NSString class]] && stats_config.stats_key.length != 0) {
        [PlivoClientObject sendStats:statsDict:CALL_ANSWERED_MSG];
    }
    if ([initOptions[@"enableTracking"] boolValue]) {
        [self logDebug:@"RTP is enabled for this user from options"];
        [PlivoClientObject calculateAverageAudioLevel:call_id];
        statsTimer = [NSTimer timerWithTimeInterval:STATS_COLLECT_INTERVAL target:self selector:@selector(sendCallIntervalStats:) userInfo:@(call_id) repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:statsTimer forMode:NSDefaultRunLoopMode];
    } else {
        [self logDebug:@"RTP is not enabled for this user from options"];
    }
}

- (void) sendCallSummaryStats:(pjsua_call_id)call_id :(BOOL)isIncoming {
    if((![initOptions[@"enableTracking"] boolValue]) && ([stats_config.stats_key isKindOfClass:[NSNull class]])) {
        return;
    }
    NSString *call_uuid_ns;
    if(isIncoming) {
        call_uuid_ns = stats_config.call_uuid;
    } else {
        call_uuid_ns = get_call_uuid(call_id);
    }
    stats_config.call_uuid = call_uuid_ns;
    stats_config.msg = CALL_SUMMARY_MSG;
    NSMutableDictionary *statsDict = [RtpStats getInitialStats:false];
    NSMutableDictionary *signalDict = [PlivoClientObject getSignallingStats];
    statsDict[@"signalling"] = signalDict;
    statsDict[@"setupOptions"] = initOptions;
    if ([stats_config.stats_key isKindOfClass:[NSString class]] && stats_config.stats_key.length != 0) {
        [PlivoClientObject sendStats:statsDict:CALL_SUMMARY_MSG];
    }
    if(statsTimer != nil) {
        [statsTimer invalidate];
    }
    if(audioTimer != nil) {
        [audioTimer invalidate];
    }
}

- (NSMutableDictionary*) getSignallingStats {
    NSMutableDictionary *signalDict =  [NSMutableDictionary dictionary];
    signalDict[@"answer_time"] = stats_config.answer_time;
    signalDict[@"call_confirmed_time"] = stats_config.call_confirmed_time;
    signalDict[@"call_initiation_time"] = stats_config.call_initiation_time;
    signalDict[@"hangup_party"] = [NSNull null];
    signalDict[@"hangup_reason"] = [NSNull null];
    signalDict[@"hangup_time"] = stats_config.hangup_time;
    signalDict[@"post_dial_delay"] = @([stats_config.postDialDelayEndTime longValue] - [stats_config.call_initiation_time longValue]);
    if(stats_config.ring_start_time != nil) {
        signalDict[@"ring_start_time"] = stats_config.ring_start_time;
    } else if(stats_config.call_progress_time != nil) {
        signalDict[@"call_progress_time"] = stats_config.call_progress_time;
    }
    return signalDict;
}

- (void) calculateAverageAudioLevel:(pjsua_call_id)call_id {
    avg_tx_level = 0;
    avg_rx_level = 0;
    [self logDebug:@"Starting audio level timer"];
    audioTimer = [NSTimer timerWithTimeInterval:1.0 target:self selector:@selector(startAudioTimer:) userInfo:@(call_id) repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:audioTimer forMode:NSDefaultRunLoopMode];
}

- (void) startAudioTimer:(NSTimer*)timer {
    unsigned tx_level, rx_level;
    pjsua_call_info call_info;
    pjsua_call_id call_id = [[timer userInfo] intValue];
    
    pj_status_t call_info_status = pjsua_call_get_info(call_id, &call_info);
    if (call_info_status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Unable to get call info, error code %d", call_info_status]];
    }
    pj_status_t signal_level_status = pjsua_conf_get_signal_level(call_info.conf_slot, &tx_level, &rx_level);
    if (signal_level_status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Unable to get signal level, error code %d", signal_level_status]];
    }
    avg_tx_level = avg_tx_level + tx_level;
    avg_rx_level = avg_rx_level + rx_level;
}

- (void) sendCallIntervalStats:(NSTimer*)timer {
    pjsua_stream_stat streamStats;
    pjsua_stream_info streamInfo;
    pjsua_call_id call_id = [[timer userInfo] intValue];
    stats_config.msg = CALL_STATS_MSG;
    
    pj_status_t status = pjsua_call_get_stream_stat(call_id, 0, &streamStats);
    if (status != PJ_SUCCESS) {
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call media state, stream stats could not be fetched, error code %d", status]];
    } else {
       pj_status_t info_status = pjsua_call_get_stream_info(call_id, 0, &streamInfo);
        if (info_status != PJ_SUCCESS) {
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"call media state, stream info could not be fetched, error code %d", status]];
        }
        [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Got RTP stats and info, storing quality stats"]];
        NSMutableDictionary *statsDict = [RtpStats getInitialStats:false];
        statsDict[@"local"] = [RtpStats getLocalStats:streamStats:streamInfo:(avg_tx_level/STATS_COLLECT_INTERVAL)];
        statsDict[@"remote"] = [RtpStats getRemoteStats:streamStats:streamInfo:(avg_rx_level/STATS_COLLECT_INTERVAL)];
        NSString *codec = [NSString stringWithUTF8String: streamInfo.info.aud.fmt.encoding_name.ptr];
        if([codec hasPrefix:@"opus"]) {
            statsDict[@"codec"] = @"opus";
        } else if ([codec hasPrefix:@"PCMU"]) {
            statsDict[@"codec"] = @"PCMU";
        } else {
            statsDict[@"codec"] = codec;
        }
        statsDict[@"networkDownlinkSpeed"] = @(-1);
        statsDict[@"networkEffectiveType"] = @"unknown";
        statsDict[@"networkType"] = [RtpStats getNetworkType:internetReach];
        if (stats_config.rtp_enabled == YES && ([stats_config.stats_key isKindOfClass:[NSString class]] && stats_config.stats_key.length != 0)) {
            [PlivoClientObject sendStats:statsDict:CALL_STATS_MSG];
        }
        avg_tx_level = 0;
        avg_rx_level = 0;
    }
}

- (void) sendStats:(NSMutableDictionary*)statsDict :(NSString*)type {
    statsDict[@"callUUID"] = stats_config.call_uuid;
    statsDict[@"corelationId"] = stats_config.call_uuid;
    statsDict[@"callstats_key"] = stats_config.stats_key;
    statsDict[@"userName"] = stats_config.username;
    statsDict[@"msg"] = stats_config.msg;
    statsDict[@"xcallUUID"] = stats_config.x_call_uuid;
    NSString *statsJson = [UtilClass convertDictToJSON:statsDict];
    if ([statsJson isEqual: @""]) {
        [self logDebug:[NSString stringWithFormat:@"Stats cannot be sent to websocket: %@", statsDict]];
    } else {
        [statsBuffer addObject:statsJson];
        statsCounter++;
        if (([type  isEqual: CALL_STATS_MSG] && (statsCounter == STATS_BUFFER_CAPACITY)) || ([type  isEqual: CALL_ANSWERED_MSG]) || ([type  isEqual: CALL_SUMMARY_MSG])) {
            if (socketConnect.readyState != 1) {
                [socketConnect openWebSocket:statsBuffer];
            } else {
                [socketConnect sendMessageWebSocket:statsBuffer];
            }
            statsCounter = 0;
        }
    }
}

- (void) getXCallUUID:(pjsip_msg*)msg {
    pj_str_t eventHeaderName = pj_str("X-CallUUID");
    pjsip_generic_string_hdr *eventHeader = (pjsip_generic_string_hdr*)pjsip_msg_find_hdr_by_name(msg, &eventHeaderName, NULL);
    if (eventHeader == NULL) {
        stats_config.x_call_uuid = [NSNull null];
    } else {
        NSString *allHeader = [NSString stringWithUTF8String: eventHeader->hvalue.ptr];
        NSArray *xCallUUID = [allHeader componentsSeparatedByString:@"\r\n"];
        stats_config.x_call_uuid = [xCallUUID objectAtIndex:0];
    }
}

- (void)GetCallStatsKey:(NSString*)password {
    __block NSMutableDictionary *resultsDictionary;
    NSDictionary *userDictionary = [[NSDictionary alloc] initWithObjectsAndKeys:stats_config.username, @"username",password,@"password",[kENDPOINTURL componentsSeparatedByString:@"@"][1],@"domain",nil];
    if ([NSJSONSerialization isValidJSONObject:userDictionary]) {
        NSError* error;
        NSData* jsonData = [NSJSONSerialization dataWithJSONObject:userDictionary options:NSJSONWritingPrettyPrinted error: &error];
        NSURL* url = [NSURL URLWithString:STATS_API_URL];
        NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:30.0];
        [request setHTTPMethod:@"POST"];
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        [request setValue:[NSString stringWithFormat:@"%lu",(unsigned long)[jsonData length]] forHTTPHeaderField:@"Content-length"];
        [request setHTTPBody:jsonData];
        __block NSError *error1 = nil;
        
        NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]];
        
        [[session dataTaskWithRequest:request
                    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                        if ([data length]>0 && error == nil) {
                            resultsDictionary = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableLeaves error:&error1];
                            stats_config.stats_key = resultsDictionary[@"data"];
                            stats_config.rtp_enabled = [resultsDictionary[@"is_rtp_enabled"] boolValue];
                        } else if ([data length]==0 && error == nil) {
                            [self logDebug:[NSString stringWithFormat:@"Call stats is disabled. Not sending stats"]];
                            [self logDebug:@" Response from validate API is null"];
                            stats_config.stats_key = [NSNull null];
                            stats_config.rtp_enabled = NO;
                        } else if( error!=nil) {
                            [self logDebug:[NSString stringWithFormat:@"Call stats is disabled. Not sending stats"]];
                            [self logDebug:[NSString stringWithFormat:@" error is calling validate API %@",error]];
                            stats_config.stats_key = [NSNull null];
                            stats_config.rtp_enabled = NO;
                        }
                    }] resume];
    }
}

+ (void)resetEndpoint {
    pjsua_destroy();
}

- (char *) getUsernameFromSipEndpoint:(NSString*)sipEndPoint
{
    NSString *haystack = sipEndPoint;
    NSString *haystackPrefix = @"sip:";
    NSString *haystackSuffix = kENDPOINTURL;
    NSRange needleRange = NSMakeRange(haystackPrefix.length,
                                      haystack.length - haystackPrefix.length - haystackSuffix.length);
    NSString *needle = [haystack substringWithRange:needleRange];
    return (char *)[needle UTF8String];
}


- (void) updateLastCallUUID{
    stats_config.last_xcall_uuid=stats_config.x_call_uuid;
    stats_config.last_call_uuid = stats_config.call_uuid;
    stats_config.last_stats_key = stats_config.stats_key;
}

- (NSString *)getLastCallUUID{
    if((stats_config.last_xcall_uuid == (id)[NSNull null] || [stats_config.last_xcall_uuid length]==0 || [stats_config.last_xcall_uuid isEqual:@""])){
        return Nil;
    }
    return stats_config.last_xcall_uuid;
}

- (NSString *)getCallUUID{
    if([stats_config.x_call_uuid isEqual:[NSNull null]]){
        return Nil;
    }
    return stats_config.x_call_uuid;
}

- (NSMutableDictionary *) validateInputs: (NSString *) callUUID : (NSInteger) rating : (NSArray *) issues : (NSString *) note : (Boolean) sendConsoleLog{
    NSMutableDictionary *status = [[NSMutableDictionary alloc] init];
    [status setObject:@"No Error" forKey:@"true"];
    
    if (callUUID == nil || [callUUID length] == 0){
        [UtilClass logDebug:CLASSFILENAME message:@"Caller UUID is mandatory"];
        [status setValue:@"Caller UUID is mandatory" forKey:@"false"];
        return status;
    }
    if (rating <= 0 || rating > 5){
        [UtilClass logDebug:CLASSFILENAME message:@"Star rating should be between 1 to 5"];
        [status setValue:@"Star rating should be between 1 to 5" forKey:@"false"];
        return status;
    }
    
    if (rating > 0 && rating <=5){
        if(note !=nil && [note length] >0 && [note length]>280){
            [UtilClass logDebug:CLASSFILENAME message:@"Note can be maximum 280 characters"];
            [status setValue:@"Comment note can be maximum 280 characters" forKey:@"false"];
            return status;
        }
        if(rating !=5 && (issues== nil || [issues count] ==0)){
            [UtilClass logDebug:CLASSFILENAME message:@"Atleast one issue is mandatory for feedback"];
            [status setValue:@"Atleast one issue is mandatory for feedback" forKey:@"false"];
            return status;
        }
        
        NSDictionary *defaultComments = DEFAULT_COMMENTS;
        NSMutableArray *issueFinal = [[NSMutableArray alloc]init];
        NSMutableArray *issueFinalToBeSend = [[NSMutableArray alloc]init];

        if(issues != nil && [issues count]>0){
            //Map the existing issues and push to final list of issues enum (issue_final)
            for (NSString* issue in issues){
                NSString * _issue = [issue uppercaseString];
                if (defaultComments[_issue]){
                    NSString * extractedIssue = defaultComments[_issue];
                    [issueFinal addObject:extractedIssue];
                    [issueFinalToBeSend addObject:issue];
                }
            }
            [status setObject:issueFinalToBeSend forKey:@"issues"];
        }
        if([issueFinalToBeSend count] == 0){
            NSArray *validIssues = [defaultComments allKeys];
            if (rating == 5) {
                [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@" Feedback with full rating without any Issues or doesn't matche from predefined list of issues %@",validIssues]];
            } else {
                [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@" Issues must be from the predefined list of issues for feedback %@",validIssues]];
                [status setValue:@"Issues must be from the predefined list of issues for feedback" forKey:@"false"];
                return status;
            }
        }
    }
    return status;
}

- (void)submitCallQualityFeedback : (NSString *) callUUID : (NSInteger) starRating : (NSArray *) issueList : (NSString *) notes : (Boolean) sendConsoleLog{
    NSMutableDictionary *status = [PlivoClientObject validateInputs : callUUID : starRating : issueList : notes : sendConsoleLog];
    if( status[@"false"]){
        [PlivoClientObject onSubmitCallQualityFeedbackValidationError:status[@"false"]];
        return;
    }
    
    if(status[@"issues"]){
        issueList = status[@"issues"];
    }
    
    __block NSMutableDictionary *resultsDictionary;
    NSDictionary *postData = [[NSDictionary alloc] initWithObjectsAndKeys:stats_config.username, @"username",stats_config.password,@"password",callUUID,@"calluuid",DOMAIN,@"domain",SOURCE,@"source",nil];
    
    if ([NSJSONSerialization isValidJSONObject:postData]) {
        NSError* error;
        NSData* jsonData = [NSJSONSerialization dataWithJSONObject:postData options:NSJSONWritingPrettyPrinted error: &error];
        NSURL* url = [NSURL URLWithString:S3BUCKET_API_URL];
        NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:30.0];
        [request setHTTPMethod:@"POST"];
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        [request setValue:[NSString stringWithFormat:@"%lu",(unsigned long)[jsonData length]] forHTTPHeaderField:@"Content-length"];
        [request setHTTPBody:jsonData];
        __block NSError *error1 = nil;
        NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]];
        [[session dataTaskWithRequest:request
                    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                        if ([data length]>0 && error == nil) {
                            NSNumber *val = [NSNumber numberWithInteger:starRating];
                            resultsDictionary = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableLeaves error:&error1];
                            NSMutableArray *issueToLower = [NSMutableArray array];
                            for (NSString *str in issueList) {
                                [issueToLower addObject:[str lowercaseString]];
                            }
                            NSOrderedSet *orderedSet = [NSOrderedSet orderedSetWithArray:issueToLower];
                            NSArray *issueWithoutDuplicates = [orderedSet array];
                            NSString * feedback = [[issueWithoutDuplicates valueForKey:@"description"] componentsJoinedByString:@" "];
                            feedback = [NSString stringWithFormat: @"%s %@ %s %@", "[",feedback,"] ",notes];
                            NSMutableDictionary *putData = [[NSMutableDictionary alloc] initWithObjectsAndKeys:val, @"overall",feedback,@"comment",nil];
                            [PlivoClientObject sendQualityFeedbackStats:issueWithoutDuplicates:callUUID:val:notes];
                            if (sendConsoleLog){
                                [putData setObject:UtilClass.consoleLog forKey:@"log"];
                            }
                            if ([NSJSONSerialization isValidJSONObject:putData]) {
                                NSError* error;
                                NSData* jsonData = [NSJSONSerialization dataWithJSONObject:putData options:NSJSONWritingPrettyPrinted error: &error];
                                NSURL* url = [NSURL URLWithString:resultsDictionary[@"data"]];
                                NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:30.0];
                                [request setHTTPMethod:@"PUT"];
                                [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
                                [request setValue:[NSString stringWithFormat:@"%lu",(unsigned long)[jsonData length]] forHTTPHeaderField:@"Content-length"];
                                [request setHTTPBody:jsonData];
                                __block NSError *error1 = nil;
                                NSURLSession *session = [NSURLSession sessionWithConfiguration:[NSURLSessionConfiguration defaultSessionConfiguration]];
                                [[session dataTaskWithRequest:request
                                            completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                                                if ([data length]==0 && error == nil) {
                                                    resultsDictionary = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableLeaves error:&error1];
                                                    [self logDebug:@" Feedback uploaded to server"];
                                                    int statusCode = (int) ((NSHTTPURLResponse *)response).statusCode;
                                                    [PlivoClientObject onSubmitCallQualityFeedbackSuccess:statusCode];
                                                }
                                                else if( error!=nil) {
                                                    [PlivoClientObject onSubmitCallQualityFeedbackFailure:error];
                                                    [self logDebug:[NSString stringWithFormat:@" Could not upload feedback to server %@",error]];
                                                }else if ( (int) ((NSHTTPURLResponse *)response).statusCode != 200){
                                                    [PlivoClientObject onSubmitCallQualityFeedbackFailure:error];
                                                    [self logDebug:[NSString stringWithFormat:@" Could not upload feedback to server , status code %d",(int) ((NSHTTPURLResponse *)response).statusCode ]];
                                                }
                                                
                                  }]resume];
                            }
                            
                        }
                        else if ([data length]==0 && error == nil) {
                            [self logDebug:[NSString stringWithFormat:@" Response from validate API is null %@",error]];
                            [PlivoClientObject onSubmitCallQualityFeedbackFailure:error];
                        } else if( error!=nil) {
                            [self logDebug:[NSString stringWithFormat:@" Error while calling S3 bucket API %@",error]];
                            [PlivoClientObject onSubmitCallQualityFeedbackFailure:error];
                        }else if ( (int) ((NSHTTPURLResponse *)response).statusCode != 200){
                            [PlivoClientObject onSubmitCallQualityFeedbackFailure:error];
                            [self logDebug:[NSString stringWithFormat:@" Could not upload feedback to server , status code %d",(int) ((NSHTTPURLResponse *)response).statusCode ]];
                        }
                        
                    }] resume];
    }
    else{
        [self logDebug:@" Error : Not able to parse request payload"];
    }
}

- (void) sendQualityFeedbackStats:(NSArray*)issueWithoutDuplicates :(NSString *)xcallUUID :(NSNumber *)val :(NSString *)notes {
    
    NSString * qualityFeedback = [[issueWithoutDuplicates valueForKey:@"description"] componentsJoinedByString:@","];
    qualityFeedback = [NSString stringWithFormat: @"%@%s%@",qualityFeedback," ",notes];
    NSMutableDictionary *info = [[NSMutableDictionary alloc] initWithObjectsAndKeys:val, @"overall",qualityFeedback,@"comment",nil];
    NSMutableDictionary *feedbackData = [[NSMutableDictionary alloc] init];
    if (xcallUUID == stats_config.last_xcall_uuid) {
        feedbackData[@"callUUID"] = stats_config.last_call_uuid;
        feedbackData[@"callstats_key"] = stats_config.last_stats_key;
        feedbackData[@"corelationId"] = stats_config.last_call_uuid;
        feedbackData[@"xcallUUID"] = stats_config.last_xcall_uuid;
    } else {
        feedbackData[@"callUUID"] = stats_config.call_uuid;
        feedbackData[@"callstats_key"] = stats_config.stats_key;
        feedbackData[@"corelationId"] = stats_config.call_uuid;
        feedbackData[@"xcallUUID"] = stats_config.x_call_uuid;
    }
    feedbackData[@"domain"] = DOMAIN;
    feedbackData[@"info"] = info;
    feedbackData[@"msg"] = @"FEEDBACK";
    feedbackData[@"source"] = STATS_SOURCE;
    feedbackData[@"sdkVersion"] = PLIVO_ENDPOINT_VER;
    feedbackData[@"timeStamp"] = [UtilClass getCurrentTimeInMilliSeconds];
    feedbackData[@"userName"] = stats_config.username;
    feedbackData[@"version"] = STATS_VERSION;
    
    NSString *statsJson = [UtilClass convertDictToJSON:feedbackData];
    [statsBuffer addObject:statsJson];
    if (socketConnect.readyState != 1) {
        [socketConnect openWebSocket:statsBuffer];
    } else {
        [socketConnect sendMessageWebSocket:statsBuffer];
    }
    
}

@end








// Call canceled or timeout from the other side before answering
//        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 488) {
//            PlivoOutgoing *outgoing = curOutCall;
//            outgoing.state = Terminated;
//
//            if(pjstrToNSStr(call_info.call_id))
//            {
//                outgoing.callId = pjstrToNSStr(call_info.call_id);
//
//            }
//
//            [PlivoClientObject onOutgoingCallRejectedNotification:outgoing];
//        }
//
//        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 480) {
//            PlivoOutgoing *outgoing = curOutCall;
//            outgoing.state = Terminated;
//
//            if(pjstrToNSStr(call_info.call_id))
//            {
//                outgoing.callId = pjstrToNSStr(call_info.call_id);
//
//            }
//
//            [PlivoClientObject onOutgoingCallRejectedNotification:outgoing];
//        }

// Check if the number is invalid
//        if (call_info.state == PJSIP_INV_STATE_DISCONNECTED && call_info.last_status == 408) {
//            PlivoOutgoing *outgoing = curOutCall;
//            outgoing.state = Terminated;
//
//            if(pjstrToNSStr(call_info.call_id))
//            {
//                outgoing.callId = pjstrToNSStr(call_info.call_id);
//
//            }
//
//            [PlivoClientObject onOutgoingCallInvalidNotification:outgoing];
//        }

//    NSString* alert = [dic objectForKey:@"alert"];
//    NSString* sound = [dic objectForKey:@"sound"];
//NSLog(@"Label %@",label);
//NSLog(@"Index %@",index);
//NSLog(@"Registrar %@",registrar);
//NSLog(@"Alert %@",alert);
//NSLog(@"Sound %@",sound);

//    else if (acc_info.status == 503) {
//
//        //NSLog(@"Plivo Connection Refused - 503");
//        [PlivoClientObject onLoginFailedNotification];
//
//    }
//    else if (PJSIP_IS_STATUS_IN_CLASS(acc_info.status, 400)) {
//
//        [PlivoClientObject onLoginFailedNotification];
//
//    }

// //NSLog(@"Registered State: @%d",userdata->registered);
// //NSLog(@"Unregistered State: @%d", userdata->unregistered);
// //NSLog(@"Login Notification Sent State: @%d", userdata->on_login_notification_sent);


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
//
//        app_config.media_cfg.enable_ice = 1;

/*
 if (app_config.capture_dev  != PJSUA_INVALID_ID ||
 app_config.playback_dev != PJSUA_INVALID_ID)
 {
 status = pjsua_set_snd_dev(app_config.capture_dev,
 app_config.playback_dev);
 }
 */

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


//    cfg->cfg.stun_host = pj_str("stun.l.google.com:19302");
//    cfg->media_cfg.enable_ice = 1;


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
 +        [[NSNotificationCenter defaultCenter]    addObserver:    self
 +                                                 selector:    @selector(handleMediaServerReset:)
 +                                                     name:    AVAudioSessionMediaServicesWereResetNotification
 +                                                   object:    sessionInstance];
 +*/
//NSLog(@"configureAudioDevice");

/*
 if (app_config.capture_dev  != PJSUA_INVALID_ID ||
 app_config.playback_dev != PJSUA_INVALID_ID)
 {
 status = pjsua_set_snd_dev(app_config.capture_dev,
 app_config.playback_dev);
 }
 */
//NSLog(@"startAudioDevice");
//NSLog(@"stopAudioDevice");

// acc_cfg.proxy[acc_cfg.proxy_cnt] = pjProxy;

// pj_strncpy_with_null(&acc_cfg.proxy[acc_cfg.proxy_cnt], &pjProxy, pj_strlen(&pjProxy)+1);
//NSLog(@"Proxy %@",proxy);
//NSLog(@"Count %d",acc_cfg.proxy_cnt);
/*
 if (app_config.capture_dev  != PJSUA_INVALID_ID ||
 app_config.playback_dev != PJSUA_INVALID_ID)
 {
 status = pjsua_set_snd_dev(app_config.capture_dev,
 app_config.playback_dev);
 }
 */
//NSLog(@"startAudioDevice");
//NSLog(@"stopAudioDevice");
/* Enable IPv6 in media transport */
//        acc_cfg.ipv6_media_use = PJSUA_IPV6_ENABLED;
