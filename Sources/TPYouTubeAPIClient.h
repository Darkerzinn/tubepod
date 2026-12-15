#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^TPYouTubeAPICompletion)(NSArray<NSDictionary *> *videos, NSString * _Nullable nextPageToken, NSError * _Nullable error);

@interface TPYouTubeAPIClient : NSObject

+ (instancetype)sharedClient;
- (BOOL)isConfigured;
- (void)fetchTrendingVideosWithPageToken:(nullable NSString *)pageToken completion:(TPYouTubeAPICompletion)completion;
- (void)searchVideosForQuery:(NSString *)query pageToken:(nullable NSString *)pageToken completion:(TPYouTubeAPICompletion)completion;

@end

NS_ASSUME_NONNULL_END
