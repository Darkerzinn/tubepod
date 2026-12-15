#import "TPYouTubeAPIClient.h"

static NSString * const TPYouTubeAPIErrorDomain = @"com.sixxdesign.tubepod.youtube-api";
static NSString * const TPYouTubeAPIKeyInfoKey = @"TubePodYouTubeAPIKey";

@interface TPYouTubeAPIClient ()
@property (nonatomic, strong) NSURLSession *session;
@end

@implementation TPYouTubeAPIClient

+ (instancetype)sharedClient {
    static TPYouTubeAPIClient *client;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        client = [[TPYouTubeAPIClient alloc] init];
    });
    return client;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
        configuration.URLCache = nil;
        configuration.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        configuration.timeoutIntervalForRequest = 25.0;
        _session = [NSURLSession sessionWithConfiguration:configuration];
    }
    return self;
}

- (NSString *)APIKey {
    id value = [[NSBundle mainBundle] objectForInfoDictionaryKey:TPYouTubeAPIKeyInfoKey];
    if (![value isKindOfClass:[NSString class]]) return nil;
    NSString *key = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return key.length ? key : nil;
}

- (BOOL)isConfigured {
    return [self APIKey].length > 0;
}

- (void)fetchTrendingVideosWithPageToken:(NSString *)pageToken completion:(TPYouTubeAPICompletion)completion {
    NSMutableDictionary *parameters = [@{
        @"chart": @"mostPopular",
        @"regionCode": @"BR",
        @"part": @"snippet",
        @"maxResults": @"20",
        @"hl": @"pt-BR"
    } mutableCopy];
    if (pageToken.length) parameters[@"pageToken"] = pageToken;
    [self performRequestForPath:@"videos" parameters:parameters isSearch:NO completion:completion];
}

- (void)searchVideosForQuery:(NSString *)query pageToken:(NSString *)pageToken completion:(TPYouTubeAPICompletion)completion {
    NSString *trimmedQuery = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmedQuery.length) {
        NSError *error = [NSError errorWithDomain:TPYouTubeAPIErrorDomain code:2 userInfo:@{NSLocalizedDescriptionKey: @"Digite os termos que deseja pesquisar."}];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(@[], nil, error); });
        return;
    }
    NSMutableDictionary *parameters = [@{
        @"q": trimmedQuery,
        @"type": @"video",
        @"part": @"snippet",
        @"maxResults": @"25",
        @"regionCode": @"BR",
        @"relevanceLanguage": @"pt",
        @"safeSearch": @"moderate",
        @"videoEmbeddable": @"true"
    } mutableCopy];
    if (pageToken.length) parameters[@"pageToken"] = pageToken;
    [self performRequestForPath:@"search" parameters:parameters isSearch:YES completion:completion];
}

- (void)performRequestForPath:(NSString *)path parameters:(NSDictionary *)parameters isSearch:(BOOL)isSearch completion:(TPYouTubeAPICompletion)completion {
    NSString *key = [self APIKey];
    if (!key.length) {
        NSError *error = [NSError errorWithDomain:TPYouTubeAPIErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: @"A chave da YouTube Data API v3 ainda não foi configurada."}];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(@[], nil, error); });
        return;
    }

    NSURLComponents *components = [NSURLComponents componentsWithString:[NSString stringWithFormat:@"https://youtube.googleapis.com/youtube/v3/%@", path]];
    NSMutableArray *queryItems = [NSMutableArray arrayWithObject:[NSURLQueryItem queryItemWithName:@"key" value:key]];
    [parameters enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *value, BOOL *stop) {
        (void)stop;
        [queryItems addObject:[NSURLQueryItem queryItemWithName:name value:value]];
    }];
    components.queryItems = queryItems;
    NSURL *URL = components.URL;
    if (!URL) {
        NSError *error = [NSError errorWithDomain:TPYouTubeAPIErrorDomain code:3 userInfo:@{NSLocalizedDescriptionKey: @"Não foi possível montar a solicitação ao YouTube."}];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(@[], nil, error); });
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:URL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:25.0];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *networkError) {
        if (networkError) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(@[], nil, networkError); });
            return;
        }
        NSError *parseError = nil;
        id JSON = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&parseError] : nil;
        NSInteger statusCode = [(NSHTTPURLResponse *)response statusCode];
        if (statusCode < 200 || statusCode >= 300 || ![JSON isKindOfClass:[NSDictionary class]]) {
            NSDictionary *errorObject = [JSON isKindOfClass:[NSDictionary class]] ? JSON[@"error"] : nil;
            NSString *message = [errorObject isKindOfClass:[NSDictionary class]] ? errorObject[@"message"] : nil;
            if (!message.length) message = parseError.localizedDescription ?: [NSString stringWithFormat:@"O YouTube respondeu com o código HTTP %ld.", (long)statusCode];
            NSError *error = [NSError errorWithDomain:TPYouTubeAPIErrorDomain code:(statusCode ?: 4) userInfo:@{NSLocalizedDescriptionKey: message}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(@[], nil, error); });
            return;
        }

        NSArray *rawItems = [JSON[@"items"] isKindOfClass:[NSArray class]] ? JSON[@"items"] : @[];
        NSMutableArray *videos = [NSMutableArray arrayWithCapacity:rawItems.count];
        for (id rawItem in rawItems) {
            if (![rawItem isKindOfClass:[NSDictionary class]]) continue;
            NSDictionary *item = rawItem;
            NSDictionary *snippet = [item[@"snippet"] isKindOfClass:[NSDictionary class]] ? item[@"snippet"] : @{};
            id rawID = item[@"id"];
            NSString *videoID = [rawID isKindOfClass:[NSString class]] ? rawID : ([rawID isKindOfClass:[NSDictionary class]] ? rawID[@"videoId"] : nil);
            if (![videoID isKindOfClass:[NSString class]] || videoID.length != 11) continue;

            NSDictionary *thumbnails = [snippet[@"thumbnails"] isKindOfClass:[NSDictionary class]] ? snippet[@"thumbnails"] : @{};
            NSDictionary *thumbnail = [thumbnails[@"high"] isKindOfClass:[NSDictionary class]] ? thumbnails[@"high"] : ([thumbnails[@"medium"] isKindOfClass:[NSDictionary class]] ? thumbnails[@"medium"] : thumbnails[@"default"]);
            NSString *thumbnailURL = [thumbnail[@"url"] isKindOfClass:[NSString class]] ? thumbnail[@"url"] : nil;
            NSString *title = [snippet[@"title"] isKindOfClass:[NSString class]] ? snippet[@"title"] : @"Vídeo do YouTube";
            NSString *channel = [snippet[@"channelTitle"] isKindOfClass:[NSString class]] ? snippet[@"channelTitle"] : @"YouTube";
            NSString *publishedAt = [snippet[@"publishedAt"] isKindOfClass:[NSString class]] ? snippet[@"publishedAt"] : @"";
            NSMutableDictionary *video = [@{
                @"videoID": videoID,
                @"title": title,
                @"channelTitle": channel,
                @"publishedAt": publishedAt
            } mutableCopy];
            if (thumbnailURL.length) video[@"thumbnailURL"] = thumbnailURL;
            [videos addObject:video];
        }
        NSString *nextPageToken = [JSON[@"nextPageToken"] isKindOfClass:[NSString class]] ? JSON[@"nextPageToken"] : nil;
        (void)isSearch;
        dispatch_async(dispatch_get_main_queue(), ^{ completion(videos, nextPageToken, nil); });
    }];
    [task resume];
}

@end
