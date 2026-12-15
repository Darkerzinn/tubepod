#import "TPYouTubeLink.h"

@implementation TPYouTubeLink

+ (BOOL)isValidVideoID:(NSString *)value {
    if (value.length != 11) return NO;
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"];
    return [value rangeOfCharacterFromSet:[allowed invertedSet]].location == NSNotFound;
}

+ (NSString *)valueForQueryItem:(NSString *)name inComponents:(NSURLComponents *)components {
    for (NSURLQueryItem *item in components.queryItems) {
        if ([item.name isEqualToString:name] && item.value.length) return item.value;
    }
    return nil;
}

+ (NSURLComponents *)componentsForText:(NSString *)text {
    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (![trimmed containsString:@"://"]) trimmed = [@"https://" stringByAppendingString:trimmed];
    return [NSURLComponents componentsWithString:trimmed];
}

+ (NSString *)videoIDFromString:(NSString *)text {
    NSString *value = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([self isValidVideoID:value]) return value;
    NSURLComponents *components = [self componentsForText:value];
    NSString *host = components.host.lowercaseString;
    if (!host.length) return nil;
    BOOL youtubeHost = [host isEqualToString:@"youtube.com"] || [host hasSuffix:@".youtube.com"] || [host isEqualToString:@"youtu.be"] || [host hasSuffix:@".youtu.be"];
    if (!youtubeHost) return nil;
    NSString *queryID = [self valueForQueryItem:@"v" inComponents:components];
    if ([self isValidVideoID:queryID]) return queryID;
    NSArray *parts = [components.path componentsSeparatedByString:@"/"];
    NSMutableArray *cleanParts = [NSMutableArray array];
    for (NSString *part in parts) if (part.length) [cleanParts addObject:part];
    if ([host isEqualToString:@"youtu.be"] || [host hasSuffix:@".youtu.be"]) {
        NSString *candidate = cleanParts.firstObject;
        return [self isValidVideoID:candidate] ? candidate : nil;
    }
    if (cleanParts.count >= 2 && ([cleanParts[0] isEqualToString:@"embed"] || [cleanParts[0] isEqualToString:@"shorts"] || [cleanParts[0] isEqualToString:@"live"])) {
        NSString *candidate = cleanParts[1];
        return [self isValidVideoID:candidate] ? candidate : nil;
    }
    return nil;
}

+ (NSString *)playlistIDFromString:(NSString *)text {
    NSURLComponents *components = [self componentsForText:text];
    NSString *host = components.host.lowercaseString;
    BOOL youtubeHost = [host isEqualToString:@"youtube.com"] || [host hasSuffix:@".youtube.com"];
    if (!youtubeHost) return nil;
    NSString *playlistID = [self valueForQueryItem:@"list" inComponents:components];
    if (playlistID.length < 8 || playlistID.length > 80) return nil;
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"];
    return [playlistID rangeOfCharacterFromSet:[allowed invertedSet]].location == NSNotFound ? playlistID : nil;
}

+ (NSURL *)searchURLForQuery:(NSString *)query {
    NSURLComponents *components = [NSURLComponents componentsWithString:@"https://m.youtube.com/results"];
    components.queryItems = @[[NSURLQueryItem queryItemWithName:@"search_query" value:query ?: @""]];
    return components.URL;
}

+ (NSURL *)watchURLForVideoID:(NSString *)videoID {
    NSURLComponents *components = [NSURLComponents componentsWithString:@"https://www.youtube.com/watch"];
    components.queryItems = @[[NSURLQueryItem queryItemWithName:@"v" value:videoID ?: @""]];
    return components.URL;
}

@end
