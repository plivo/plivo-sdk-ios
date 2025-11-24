//
//  RtpStats.m
//  PlivoVoiceKit
//
//  Created by Venkata Sri Ram Karthik on 25/03/19.
//  Copyright © 2019 Plivo. All rights reserved.
//

#include <sys/utsname.h>
#import <mach-o/arch.h>
#import <pjsua-lib/pjsua.h>
#include <math.h>
#import "SEGReachability.h"
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import "RtpStats.h"
#import "Constants.h"
#import "UtilClass.h"
#import "PlivoEndpoint.h"

static struct rtp_stats_config
{
    float localFractionLoss;
    float remoteFractionLoss;
    int localPacketsLost;
    int localPacketsSent;
    int remotePacketsLost;
    int remotePacketsReceived;
    int prePacketsReceived;
    int prePacketsSent;
    int preRemotePacketsLoss;
    int preLocalPacketsLoss;
} rtp_stats_config;

NSMutableArray *rttArray, *mosArray, *jitterLocalArray, *jitterRemoteArray, *packetLossLocalArray, *packetLossRemoteArray, *audioLevelLocalArray, *audioLevelRemoteArray;

NSMutableDictionary *mediaStorage, *mediaWarning;

NSString *codecName;

@implementation RtpStats

- (id) init
{
    mediaStorage = [[NSMutableDictionary alloc] init];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"rtt"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"mos"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"jitterLocalMeasures"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"jitterRemoteMeasures"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"packetLossLocalMeasures"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"packetLossRemoteMeasures"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"audioLevelLocalMeasures"];
    [mediaStorage setObject:[[NSMutableArray alloc] init]  forKey:@"audioLevelRemoteMeasures"];
    
    mediaWarning = [[NSMutableDictionary alloc] init];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"rtt"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"mos"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"jitterLocalMeasures"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"jitterRemoteMeasures"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"packetLossLocalMeasures"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"rtpacketLossRemoteMeasurest"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"audioLevelLocalMeasures"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"audioLevelRemoteMeasures"];
    [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:@"microphoneAccess"];
    return self;
}

static NSString * getDarwinVersion(void) {
    struct utsname u;
    (void) uname(&u);
    return [NSString stringWithFormat:@"Darwin/%@", [NSString stringWithUTF8String:u.release]];
}

static NSString * getCFNetworkVersion(void) {
    return [NSString stringWithFormat:@"CFNetwork/%@", [NSBundle bundleWithIdentifier:@"com.apple.CFNetwork"].infoDictionary[@"CFBundleShortVersionString"]];
}

static NSString* getDeviceVersion()
{
    NSString *systemName = [UIDevice currentDevice].systemName;
    NSString *systemVersion = [UIDevice currentDevice].systemVersion;
    return [NSString stringWithFormat:@"%@/%@", systemName, systemVersion];
}

static NSString* getDeviceName()
{
    struct utsname systemInfo;
    uname(&systemInfo);
    return [NSString stringWithUTF8String:systemInfo.machine];
}

static NSString* getAppName()
{
    NSString* appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
    return [NSString stringWithFormat:@"%@", appName];
}

static NSString* getAppVersion()
{
    NSString* appVersion = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    return [NSString stringWithFormat:@"%@", appVersion];
}

static NSString* getArchitecture()
{
    const NXArchInfo *info = NXGetLocalArchInfo();
    NSString *typeOfCpu = [NSString stringWithUTF8String:info->description];
    return [NSString stringWithFormat:@"%@", typeOfCpu];
}

static NSString* getUAString() {
    return [NSString stringWithFormat:@"%@/%@ %@ %@ %@ %@ %@", getAppName(), getAppVersion(), getDeviceName(), getDeviceVersion(), getCFNetworkVersion(), getDarwinVersion(), getArchitecture()];
}

static float getMOS(pjsua_stream_stat streamStats, NSString* statsType) {
    //Calculate R
    float jitter = 0.0, fractionLoss = 0.0, R = 0.0, MOS = 0.0;
    
    if ([statsType  isEqual: @"local"]) {
        jitter = (float)streamStats.rtcp.tx.jitter.last/1000;
        fractionLoss = rtp_stats_config.localFractionLoss;
    } else {
        jitter = (float)streamStats.rtcp.rx.jitter.last/1000;
        fractionLoss = rtp_stats_config.remoteFractionLoss;
    }
    
    float effectiveLatency = (streamStats.rtcp.rtt.last / 2000.0f) + (jitter * 2) + 10;
    if(effectiveLatency < 160){
        R = 93.2f - (effectiveLatency/40);
    }else{
        R = 93.2f - (effectiveLatency - 120)/10;
    }
    R = R - (100 * fractionLoss * 2.5);
    if (R <= 0) {
        MOS = 1;
    } else if (R > 100) {
        MOS = 4.5;
    } else {
        MOS = 1 + 0.035f * R + 7.10f/1000000 * R * (R - 60) * (100 - R);
    }
    return MOS;
}

static float getAudioLevel(float audioLevelAmplitude) {
    float audioLevelDecibles = -100.0;
    if (audioLevelAmplitude != 0) {
        audioLevelDecibles = 20 * log10(audioLevelAmplitude/255.0);
    }
    float audioLevel = [[NSString stringWithFormat:@"%.03f", audioLevelDecibles] floatValue];
    return audioLevel;
}

static void calculateFractionLoss(pjsua_stream_stat streamStats) {
    rtp_stats_config.localPacketsLost = streamStats.rtcp.tx.loss - rtp_stats_config.preLocalPacketsLoss;
    rtp_stats_config.localPacketsSent = streamStats.rtcp.tx.pkt - rtp_stats_config.prePacketsSent;
    rtp_stats_config.localFractionLoss = (rtp_stats_config.localPacketsLost == 0 && rtp_stats_config.localPacketsSent == 0) ? 0.0 : (rtp_stats_config.localPacketsSent == 0) ? 1.0 : (float)rtp_stats_config.localPacketsLost / rtp_stats_config.localPacketsSent ;
    
    
    rtp_stats_config.remotePacketsLost = streamStats.rtcp.rx.loss - rtp_stats_config.preRemotePacketsLoss;
    rtp_stats_config.remotePacketsReceived = streamStats.rtcp.rx.pkt - rtp_stats_config.prePacketsReceived+rtp_stats_config.remotePacketsLost;
    rtp_stats_config.remoteFractionLoss = (rtp_stats_config.remotePacketsLost == 0 && rtp_stats_config.remotePacketsReceived == 0 ) ? 0.0 : (rtp_stats_config.remotePacketsReceived == 0) ? 1.0 : (float)rtp_stats_config.remotePacketsLost / rtp_stats_config.remotePacketsReceived;
    
    basePackets(streamStats);
}

static void basePackets(pjsua_stream_stat streamStats) {
    rtp_stats_config.prePacketsReceived = streamStats.rtcp.rx.pkt;
    rtp_stats_config.prePacketsSent = streamStats.rtcp.tx.pkt;
    rtp_stats_config.preRemotePacketsLoss = streamStats.rtcp.rx.loss;
    rtp_stats_config.preLocalPacketsLoss = streamStats.rtcp.tx.loss;
}

static void processMetrics(NSString *type, float val, NSString *msg, NSString *desc, NSString *stream) {
    NSMutableArray *metricObj = mediaStorage[type];
    if([metricObj count] == 2) {
        [metricObj addObject:@(val)];
        NSMutableArray *totMetricObj = filterMetricObj(metricObj, type);
        if([totMetricObj count] >=2) {
            [mediaWarning setObject:[NSNumber numberWithBool:TRUE] forKey:type];
            float avg = [[totMetricObj valueForKeyPath:@"@avg.floatValue"] floatValue];
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Getting %@: %@", msg, [totMetricObj componentsJoinedByString:@","]]];
            [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :avg :true :desc :stream];
        } else {
            if (mediaWarning[type]) {
                [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:type];
                [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :0 :false :desc :stream];
            }
        }
    } else {
        [metricObj addObject:@(val)];
    }
    if([metricObj count] == 3) {
        [metricObj removeObjectsInRange:(NSRange){0, 1}];
    }
}

static NSMutableArray* filterMetricObj(NSMutableArray *metricObj, NSString *type) {
    NSMutableArray *totMetricObj = [[NSMutableArray alloc] init];
    for (id obj in metricObj) {
        if([type isEqualToString:@"rtt"]) {
            if([obj floatValue] > 400) {
                [totMetricObj addObject:obj];
            }
        }
        else if([type isEqualToString:@"mos"]) {
            if([obj floatValue] < 3.5) {
                [totMetricObj addObject:obj];
            }
        }
        else if([type isEqualToString:@"jitterLocalMeasures"] || [type isEqualToString:@"jitterRemoteMeasures"]) {
            if([obj floatValue] > 30) {
                [totMetricObj addObject:obj];
            }
        }
        else if([type isEqualToString:@"packetLossLocalMeasures"] || [type isEqualToString:@"packetLossRemoteMeasures"]) {
            if([codecName hasPrefix:@"PCMU"]){
                if([obj floatValue] >= 0.02) {
                    [totMetricObj addObject:obj];
                }
            }else{
                if([obj floatValue] >= 0.10) {
                    [totMetricObj addObject:obj];
                }
            }
        }
    }
    return totMetricObj;
}

static void processAudioLevel(NSString *type, float val, NSString *msg, NSString *desc, NSString *stream)
{
    NSMutableArray *metricObj = mediaStorage[type];
    if([metricObj count] == 2) {
        [metricObj addObject:@(val)];
        NSMutableDictionary *identicalCollector = [[NSMutableDictionary alloc] init];
        float audioVol = 0.0;
        for (id obj in metricObj) {
            if ([identicalCollector objectForKey:@([obj floatValue])] != nil) {
                [identicalCollector setObject: [NSNumber numberWithInt:
                                                [[identicalCollector objectForKey: @([obj floatValue])] intValue] + 1]
                                       forKey: @([obj floatValue])];
            } else {
                [identicalCollector setObject: [NSNumber numberWithInt:1] forKey: @([obj floatValue])];
            }
            if ([[identicalCollector objectForKey:@([obj floatValue])] intValue] >=2 ) {
                audioVol = [obj floatValue];
            }
        }
        if (audioVol == -100) {
            [mediaWarning setObject:[NSNumber numberWithBool:TRUE] forKey:type];
            [UtilClass logDebug:CLASSFILENAME message:[NSString stringWithFormat:@"Audio mute detected for %@: %@", type, [metricObj componentsJoinedByString:@","]]];
            [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :audioVol :true :desc :stream];
        } else {
            if (mediaWarning[type]) {
                [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:type];
                [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :0 :false :desc :stream];
            }
        }
    } else {
        [metricObj addObject:@(val)];
    }
    if([metricObj count] == 3) {
        [metricObj removeObjectsInRange:(NSRange){0, 1}];
    }
}

static void checkMicrophoneAccess(NSString *type, int bytes, float audioLevel, NSString *msg) {
    if (bytes == 0 && audioLevel == -100) {
        [mediaWarning setObject:[NSNumber numberWithBool:TRUE] forKey:type];
        [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :0 :true :@"Access to microphone not given" :@"None"];
    } else {
        if (mediaWarning[type]) {
            [mediaWarning setObject:[NSNumber numberWithBool:FALSE] forKey:type];
            [PlivoEndpoint emitMediaMetrics:@"network" :@"warning" :msg :0 :false :@"Access to microphone given" :@"None"];
        }
    }
}

+ (NSMutableDictionary*)getInitialStats:(BOOL)isCallAnswered {
    if(isCallAnswered) {
        rtp_stats_config.preLocalPacketsLoss = 0;
        rtp_stats_config.prePacketsSent = 0;
        rtp_stats_config.preRemotePacketsLoss = 0;
        rtp_stats_config.prePacketsReceived = 0;
    }
    NSMutableDictionary *dict =  [NSMutableDictionary dictionary];
    NSArray *sdkVersion = [PLIVO_ENDPOINT_VER componentsSeparatedByString:@"."];
    NSString *appVersionString = getAppVersion();
    NSArray *appVersion = [appVersionString componentsSeparatedByString:@"."];
    
    NSDictionary *sdkInfo = @{@"userAgent":getUAString(), @"sdkVersionMajor": [sdkVersion objectAtIndex:0], @"sdkVersionMinor": [sdkVersion objectAtIndex:1], @"sdkVersionPatch": [sdkVersion objectAtIndex:2], @"clientName": getAppName(), @"deviceOs": [UIDevice currentDevice].systemName, @"devicePlatform": getArchitecture(), @"domain": [kENDPOINTURL componentsSeparatedByString:@"@"][1], @"sdkName": SDK_NAME, @"source": STATS_SOURCE, @"version": STATS_VERSION, @"timeStamp": [UtilClass getCurrentTimeInMilliSeconds]};
    [dict addEntriesFromDictionary:sdkInfo];
    
    if (appVersion.count == 3) {
        dict[@"clientVersionMajor"] = [appVersion objectAtIndex:0];
        dict[@"clientVersionMinor"] = [appVersion objectAtIndex:1];
        dict[@"clientVersionPatch"] = [appVersion objectAtIndex:2];
    } else {
        dict[@"clientVersionMajor"] = [NSNull null];
        dict[@"clientVersionMinor"] = [NSNull null];
        dict[@"clientVersionPatch"] = [NSNull null];
    }
    return dict;
}

+ (NSDictionary*) getLocalStats:(pjsua_stream_stat)streamStats :(pjsua_stream_info)streamInfo :(float)audioLevel {
    float MOSLocal = 0.0, MOSRemote = 0.0, MOS = 0.0, rtt = 0.0, jitter = 0.0, audioLevelLocal = 0.0;
    calculateFractionLoss(streamStats);
    MOSLocal = getMOS(streamStats, @"local");
    MOSRemote = getMOS(streamStats, @"remote");
    MOS = MIN(MOSLocal, MOSRemote);
    codecName = @(streamInfo.info.aud.fmt.encoding_name.ptr);
    rtt = (streamStats.rtcp.rtt.last/2000.0f);
    jitter = (streamStats.rtcp.tx.jitter.last/1000.0f);
    audioLevelLocal = getAudioLevel(audioLevel);
    
    NSDictionary *localStatsDict =  @{@"audioLevel":@(audioLevelLocal), @"bytesSent":@(streamStats.rtcp.tx.bytes), @"fractionLoss":@([[NSString stringWithFormat:@"%.03f", rtp_stats_config.localFractionLoss] floatValue]), @"rtt":[NSString stringWithFormat:@"%.03f",rtt], @"mos":[NSString stringWithFormat:@"%.03f", MOS], @"jitter":[NSString stringWithFormat:@"%.03f",jitter], @"packetsLost":@(streamStats.rtcp.tx.loss), @"packetsSent":@(streamStats.rtcp.tx.pkt), @"ssrc":@(streamInfo.info.aud.ssrc)};
    
    processMetrics(@"rtt", rtt, @"high_rtt", @"high latency detected, can result delay in audio", @"None");
    processMetrics(@"mos", MOS, @"low_mos", @"low Mean Opinion Score (MOS)", @"None");
    processMetrics(@"jitterLocalMeasures", jitter, @"high_jitter", @"high jitter detected due to network congestion, can result in audio quality problems", @"local");
    processMetrics(@"packetLossLocalMeasures", rtp_stats_config.localFractionLoss, @"high_packetloss", @"high packet loss is detected on media stream, can result in choppy audio or dropped call", @"local");
    processAudioLevel(@"audioLevelLocalMeasures", audioLevelLocal, @"no_audio_received", @"no audio packets received", @"local");
    checkMicrophoneAccess(@"microphoneAccess", streamStats.rtcp.tx.bytes, audioLevelLocal, @"no_microphone_access");
    return localStatsDict;
}

+ (NSDictionary*) getRemoteStats:(pjsua_stream_stat)streamStats :(pjsua_stream_info)streamInfo :(float)audioLevel {
    float audioLevelRemote = 0.0;
    audioLevelRemote = getAudioLevel(audioLevel);
    NSDictionary *remoteStatsDict =  @{@"audioLevel":@(audioLevelRemote), @"bytesReceived":@(streamStats.rtcp.rx.bytes), @"fractionLoss":@([[NSString stringWithFormat:@"%.03f", rtp_stats_config.remoteFractionLoss] floatValue]), @"jitter":[NSString stringWithFormat:@"%.03f",(streamStats.rtcp.rx.jitter.last/1000.0f)], @"packetsLost":@(streamStats.rtcp.rx.loss), @"packetsReceived":@(streamStats.rtcp.rx.pkt), @"ssrc":@(streamInfo.info.aud.ssrc)};
    
    processMetrics(@"jitterRemoteMeasures", (streamStats.rtcp.rx.jitter.last/1000.0f), @"high_jitter", @"high jitter detected due to network congestion, can result in audio quality problems", @"remote");
    processMetrics(@"packetLossRemoteMeasures", rtp_stats_config.remoteFractionLoss, @"high_packetloss", @"high packet loss is detected on media stream, can result in choppy audio or dropped call", @"remote");
    processAudioLevel(@"audioLevelRemoteMeasures", audioLevelRemote, @"no_audio_received", @"no audio packets received", @"remote");
    return remoteStatsDict;
}

+ (NSString*) getNetworkType:(SEGReachability *)curReach {
    SEGNetworkStatus status = [curReach currentReachabilityStatus];
    if (status == SEGReachableViaWiFi)
    {
        return @"wifi";
    } else if (status == SEGReachableViaWWAN)
    {
        return @"mobile";
    } else {
        return @"unknown";
    }
}

@end
