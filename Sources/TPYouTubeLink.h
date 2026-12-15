#import <Foundation/Foundation.h>

@interface TPYouTubeLink : NSObject
+ (NSString *)videoIDFromString:(NSString *)text;
+ (NSString *)playlistIDFromString:(NSString *)text;
+ (NSURL *)searchURLForQuery:(NSString *)query;
+ (NSURL *)watchURLForVideoID:(NSString *)videoID;
@end
