#import <UIKit/UIKit.h>

@interface TPBrowseViewController : UIViewController <UISearchBarDelegate, UIWebViewDelegate>
@property (nonatomic, copy) void (^onSelectContent)(NSString *videoID, NSString *playlistID, NSString *title);
- (instancetype)initWithQuery:(NSString *)query;
@end
