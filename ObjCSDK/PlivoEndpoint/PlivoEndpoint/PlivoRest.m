//
//  PlivoRest.m
//  PlivoEndpoint
//
//  Copyright (c) 2013 Plivo Inc. All rights reserved.
//  Use of this software is subject to the
//  terms mentioned here, http://plivo.com/terms/

#import "PlivoRest.h"
#import "Plivo_AFHTTPClient.h"
#import "Plivo_AFJSONRequestOperation.h"
#import "Plivo_AFNetworkActivityIndicatorManager.h"

@interface PlivoRestImplementation : AFHTTPClient {
    NSString *plivoAuthID;
}

- (void)setAuthId:(NSString *)authID andAuthToken:(NSString *)authToken;

- (id)initWithBaseURL:(NSURL *)url;

+ (PlivoRestImplementation *)sharedManager;

@end

@implementation PlivoRestImplementation

- (void)setAuthId:(NSString *)authID andAuthToken:(NSString *)authToken
{
    [self clearAuthorizationHeader];
    [self setAuthorizationHeaderWithUsername:authID password:authToken];
    plivoAuthID = authID;
}

- (id)initWithBaseURL:(NSURL *)url
{
    self = [super initWithBaseURL:url];
    if(!self)
        return nil;
    
    [self registerHTTPOperationClass:[AFJSONRequestOperation class]];
    [self setDefaultHeader:@"Accept" value:@"application/json"];
    [self setParameterEncoding:AFJSONParameterEncoding];
    
    [[AFNetworkActivityIndicatorManager sharedManager] setEnabled:YES];
    
    return self;
}

+ (PlivoRestImplementation *)sharedManager
{
    static dispatch_once_t pred;
    static PlivoRestImplementation *_sharedManager = nil;
    
    dispatch_once(&pred, ^{
        _sharedManager = [[self alloc] initWithBaseURL:[NSURL URLWithString:@"https://api.plivo.com/v1/"]];
    });
    return _sharedManager;
}

@end

@interface NSDictionary (Merging)
- (NSMutableDictionary*)dictionaryByMergingDictionary:(NSDictionary*)d;
@end

@implementation NSDictionary (Merging)
- (NSMutableDictionary *)dictionaryByMergingDictionary:(NSDictionary*)d {
    NSMutableDictionary *mutDict = [self mutableCopy];
    [mutDict addEntriesFromDictionary:d];
    return mutDict;
}
@end

@interface PlivoRest()

@property (readwrite, copy) NSString *authID;

@end


@implementation PlivoRest : NSObject

@synthesize delegate;
@synthesize authID = _authID;

- (id)initWithAuthId:(NSString *)authID andAuthToken:(NSString *)authToken
{
    [[PlivoRestImplementation sharedManager] setAuthId:authID andAuthToken:authToken];
    self.authID = authID;
    self = [super init];
    return self;
}

- (void)account
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/",self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation,id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Account/GET"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Account/GET"];
        }
    }];
}

- (void)accountUpdate:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Account/UPDATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Account/UPDATE"];
        }
    }];
}

- (void)subaccountCreate:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/CREATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/CREATE"];
        }
    }];
}

- (void)subaccount
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/RETRIEVE"];
        }
    }];
}

- (void)subaccount:(NSString *)subaccountID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/%@/", self.authID, subaccountID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/RETRIEVE"];
        }
    }];
}

- (void)subaccountUpdate:(NSString *)subaccountID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/%@/", self.authID, subaccountID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/UPDATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/UPDATE"];
        }
    }];
}

- (void)subaccountDelete:(NSString *)subaccountID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/%@/", self.authID, subaccountID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/DELETE"];
        }
    }];
}

- (void)subaccountDelete:(NSString *)subaccountID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Subaccount/%@/", self.authID, subaccountID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Subaccount/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Subaccount/DELETE"];
        }
    }];
}

- (void)endpoint
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/RETRIEVE"];
        }
    }];
}

- (void)endpoint:(NSString *)endpointID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/%@/", self.authID, endpointID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/RETRIEVE"];
        }
    }];
}

- (void)endpoint:(NSString *)endpointID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/%@/", self.authID, endpointID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/RETRIEVE"];
        }
    }];
}

- (void)endpointCreate:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/CREATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/CREATE"];
        }
    }];
}

- (void)endpointDelete:(NSString *)endpointID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/%@/", self.authID, endpointID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/DELETE"];
        }
    }];
}

- (void)endpointDelete:(NSString *)endpointID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/%@/", self.authID, endpointID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/DELETE"];
        }
    }];
}

- (void)endpointUpdate:(NSString *)endpointID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Endpoint/%@/", self.authID, endpointID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Endpoint/UPDATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Endpoint/UPDATE"];
        }
    }];
}

- (void)application
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Application/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Application/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Application/RETRIEVE"];
        }
    }];
}

- (void)application:(NSString *)appID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Application/%@/", self.authID, appID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Application/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Application/RETRIEVE"];
        }
    }];
}

- (void)applicationCreate:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Application/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Application/CREATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Application/CREATE"];
        }
    }];
}

- (void)applicationUpdate:(NSString *)appID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Application/%@/", self.authID, appID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Application/UPDATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Application/UPDATE"];
        }
    }];
}

- (void)applicationDelete:(NSString *)appID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Application/%@/", self.authID, appID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Application/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Application/DELETE"];
        }
    }];
}

- (void)number
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Number/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RETRIEVE"];
        }
    }];
}

- (void)number:(NSString *)number
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Number/%@/", self.authID, number];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RETRIEVE"];
        }
    }];
}

- (void)numberUpdate:(NSString *)number withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Number/%@/", self.authID, number];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/UPDATE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/UPDATE"];
        }
    }];
}

- (void)numberUnrent:(NSString *)number
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Number/%@/", self.authID, number];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/DELETE"];
        }
    }];
}

- (void)numberUnrent:(NSString *)number withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Number/%@/", self.authID, number];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/DELETE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/DELETE"];
        }
    }];
}

- (void)numberSearch:(NSString *)countryISO
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/AvailableNumberGroup/", self.authID];
    
    NSDictionary *params = [[NSDictionary alloc] initWithObjectsAndKeys:countryISO,@"country_iso", nil];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RETRIEVE"];
        }
    }];
}

- (void)numberSearch:(NSString *)countryISO withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/AvailableNumberGroup/", self.authID];
    
    NSDictionary *newparams = [[NSDictionary alloc] initWithObjectsAndKeys:countryISO, @"country_iso", nil];
    
    NSMutableDictionary *finalParams = [newparams dictionaryByMergingDictionary:params];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:finalParams success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RETRIEVE"];
        }
    }];
}

- (void)numberRent:(NSString *)groupID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/AvailableNumberGroup/%@/", self.authID, groupID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RENT"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RENT"];
        }
    }];
}

- (void)numberRent:(NSString *)groupID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/AvailableNumberGroup/%@/", self.authID, groupID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Number/RENT"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Number/RENT"];
        }
    }];
}

- (void)conference
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/RETRIEVE"];
        }
    }];
}

- (void)conference:(NSString *)conferenceName
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/RETRIEVE"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/RETRIEVE"];
        }
    }];
}

- (void)conferenceHangup
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/", self.authID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceHangup:(NSString *)conferenceName
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceHangupMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceKickMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Kick/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceMuteMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Mute/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceUnmuteMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Mute/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/Unmute"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/Unmute"];
        }
    }];
}

- (void)conferencePlaySound:(NSString *)conferenceName andMemberID:(NSString *)memberID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Play/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferencePlaySpeak:(NSString *)conferenceName andMemberID:(NSString *)memberID andText:(NSString *)text withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Speak/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceStopSound:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Play/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceStopSpeak:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Speak/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceDeafMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Deaf/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceUndeafMember:(NSString *)conferenceName andMemberID:(NSString *)memberID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Member/%@/Deaf/", self.authID, conferenceName, memberID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/HANGUP"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/HANGUP"];
        }
    }];
}

- (void)conferenceRecordStart:(NSString *)conferenceName
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Record/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/Record"];
        }
    }];
}

- (void)conferenceRecordStart:(NSString *)conferenceName withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Record/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/Record"];
        }
    }];
}

- (void)conferenceRecordStop:(NSString *)conferenceName
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Record/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/Record"];
        }
    }];
}

- (void)conferenceRecordStop:(NSString *)conferenceName withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Conference/%@/Record/", self.authID, conferenceName];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Conference/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Conference/Record"];
        }
    }];
}

- (void)messageSend:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Message/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Message/Send"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Message/Send"];
        }
    }];
}

- (void)messageDetails
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Message/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Message/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Message/Details"];
        }
    }];
}

- (void)messageDetails:(NSString *)messageUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Message/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Message/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Message/Details"];
        }
    }];
}

- (void)recordings
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Recording/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Recording/GET"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Recording/GET"];
        }
    }];
}

- (void)recordings:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Recording/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Recording/GET"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Recording/GET"];
        }
    }];
}

- (void)recording:(NSString *)recordingID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Recording/%@/", self.authID, recordingID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Recording/GET"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Recording/GET"];
        }
    }];
}

- (void)recording:(NSString *)recordingID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Recording/%@/", self.authID, recordingID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Recording/GET"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Recording/GET"];
        }
    }];
}

- (void)callOutbound:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/", self.authID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Outbound"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Outbound"];
        }
    }];
}

- (void)callDetails
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Details"];
        }
    }];
}

- (void)callDetails:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/", self.authID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Details"];
        }
    }];
}

- (void)callDetail:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Details"];
        }
    }];
}

- (void)callDetail:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Details"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Details"];
        }
    }];
}

- (void)callLiveDetails
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/", self.authID];
    
    NSDictionary *params = [[NSDictionary alloc] initWithObjectsAndKeys:@"live", @"status", nil];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/LiveDetails"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/LiveDetails"];
        }
    }];
}

- (void)callLiveDetail:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    NSDictionary *params = [[NSDictionary alloc] initWithObjectsAndKeys:@"live", @"status", nil];
    
    [[PlivoRestImplementation sharedManager] getPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/LiveDetails"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/LiveDetails"];
        }
    }];
}

- (void)callHangup:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Hangup"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Hangup"];
        }
    }];
}

- (void)callTransfer:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Transfer"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Transfer"];
        }
    }];
}

- (void)callTransfer:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Transfer"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Transfer"];
        }
    }];
}

- (void)callRecord:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Record/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Record"];
        }
    }];
}

- (void)callRecord:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Record/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Record"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Record"];
        }
    }];
}

- (void)callRecordStop:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Record/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/RecordStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/RecordStop"];
        }
    }];
}

- (void)callRecordStop:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Record/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/RecordStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/RecordStop"];
        }
    }];
}

- (void)callPlay:(NSString *)callUUID andUrl:(NSString *)url
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Play/", self.authID, callUUID];
    
    NSDictionary *params = [[NSDictionary alloc] initWithObjectsAndKeys:url, @"urls", nil];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Play"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Play"];
        }
    }];
}

- (void)callPlay:(NSString *)callUUID andUrl:(NSString *)url withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Play/", self.authID, callUUID];
    
    NSDictionary *newparams = [[NSDictionary alloc] initWithObjectsAndKeys:url, @"urls", nil];
    
    NSMutableDictionary *finalParams = [newparams dictionaryByMergingDictionary:params];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:finalParams success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Play"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Play"];
        }
    }];
}

- (void)callPlayStop:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Play/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/PlayStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/PlayStop"];
        }
    }];
}

- (void)callPlayStop:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Play/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/PlayStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/PlayStop"];
        }
    }];
}

- (void)callSpeak:(NSString *)callUUID andText:(NSString *)text
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Speak/", self.authID, callUUID];
    
    NSDictionary *params = [[NSDictionary alloc] initWithObjectsAndKeys:text, @"text", nil];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Speak"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Speak"];
        }
    }];
}

- (void)callSpeak:(NSString *)callUUID andText:(NSString *)text withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Speak/", self.authID, callUUID];
    
    NSDictionary *newparams = [[NSDictionary alloc] initWithObjectsAndKeys:text, @"text", nil];
    
    NSMutableDictionary *finalParams = [newparams dictionaryByMergingDictionary:params];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:finalParams success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/Speak"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/Speak"];
        }
    }];
}

- (void)callSpeakStop:(NSString *)callUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Speak/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/SpeakStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/SpeakStop"];
        }
    }];
}

- (void)callSpeakStop:(NSString *)callUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/Speak/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/SpeakStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/SpeakStop"];
        }
    }];
}

- (void)dtmfSend:(NSString *)callUUID andDigits:(NSString *)digits
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/DTMF/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/SpeakStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/SpeakStop"];
        }
    }];
}

- (void)dtmfSend:(NSString *)callUUID andDigits:(NSString *)digits withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Call/%@/DTMF/", self.authID, callUUID];
    
    [[PlivoRestImplementation sharedManager] postPath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Call/SpeakStop"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Call/SpeakStop"];
        }
    }];
}

- (void)cancelRequest:(NSString *)requestUUID
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Request/%@/", self.authID, requestUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:nil success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Request/Cancel"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Request/Cancel"];
        }
    }];
}

- (void)cancelRequest:(NSString *)requestUUID withParams:(NSDictionary *)params
{
    NSString *path = [[NSString alloc] initWithFormat:@"Account/%@/Request/%@/", self.authID, requestUUID];
    
    [[PlivoRestImplementation sharedManager] deletePath:path parameters:params success:^(AFHTTPRequestOperation *operation, id responseObject) {
        if ([self.delegate respondsToSelector: @selector(successWithResponse:andIdentifier:)]) {
            [delegate successWithResponse:responseObject andIdentifier:@"Request/Cancel"];
        }
    } failure:^(AFHTTPRequestOperation *operation, NSError *error) {
        if ([self.delegate respondsToSelector: @selector(failureWithError:andIdentifier:)]) {
            [delegate failureWithError:error andIdentifier:@"Request/Cancel"];
        }
    }];
}


@end
