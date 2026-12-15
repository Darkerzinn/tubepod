#import <UIKit/UIKit.h>

@interface TPPlayerViewController : UIViewController
@property (nonatomic, copy) void (^onTitleUpdate)(NSString *title);
@property (nonatomic, copy) void (^onFavoriteChange)(BOOL isFavorite, NSString *title);
- (instancetype)initWithVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title favorite:(BOOL)favorite;
@end
