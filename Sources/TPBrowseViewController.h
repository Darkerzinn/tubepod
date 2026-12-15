#import <UIKit/UIKit.h>

@interface TPBrowseViewController : UIViewController <UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate, UIScrollViewDelegate>
@property (nonatomic, copy) void (^onSelectContent)(NSString *videoID, NSString *playlistID, NSString *title, NSDictionary *metadata);
- (instancetype)initWithQuery:(NSString *)query;
@end
