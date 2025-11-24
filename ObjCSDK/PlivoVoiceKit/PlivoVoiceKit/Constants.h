#define kENDPOINTURL @"@phone.plivo.com"
#define kREGURI @"mobile.phone.plivo.com"
#define STATS_API_URL @"https://stats.plivo.com/v1/browser/validate/"
#define STATSSOCKET_URL @"wss://insights.plivo.com/ws"
#define S3BUCKET_API_URL @"https://stats.plivo.com/v1/browser/bucketurl/"
#define DOMAIN @"phone.plivo.com"

#define CLASSFILENAME [[NSString stringWithUTF8String:__FILE__] lastPathComponent]
#define ERRORDOMAIN @"com.plivo.PlivoVoiceKit"


//Call Stats
#define SDK_NAME @"PlivoIOSSDK"
#define STATS_SOURCE @"iOSSDK"
#define STATS_VERSION @"v1"
#define PLIVO_ENDPOINT_VER @"2.1.17"
#define CALL_ANSWERED_MSG @"CALL_ANSWERED"
#define CALL_STATS_MSG @"CALL_STATS"
#define CALL_SUMMARY_MSG @"CALL_SUMMARY"
#define OUTGOING_ANSWERED_INFO @"Outgoing call answered"
#define INCOMING_ANSWERED_INFO @"Incoming call answered"
#define SOURCE @"ios"
#define STATS_BUFFER_CAPACITY 1
#define STATS_COLLECT_INTERVAL 5.0
#define ANSWER_INVITE_CHECK_INTERVAL 5.0
#define RING_INVITE_CHECK_INTERVAL 40.0
#define MIN_AVERAGE_BITRATE 8000
#define MAX_AVERAGE_BITRATE 48000

#define DEFAULT_COMMENTS @{@"AUDIO_LAG" : @"audio_lag",\
@"BROKEN_AUDIO" : @"broken_audio",\
@"CALL_DROPPED" : @"call_dropped",\
@"CALLERID_ISSUES" : @"callerid_issue",\
@"DIGITS_NOT_CAPTURED" : @"digits_not_captured",\
@"ECHO" : @"echo",\
@"HIGH_CONNECT_TIME" : @"high_connect_time",\
@"LOW_AUDIO_LEVEL" : @"low_audio_level",\
@"ONE_WAY_AUDIO" : @"one_way_audio",\
@"OTHERS" : @"others",\
@"ROBOTIC_AUDIO" : @"robotic_audio"}