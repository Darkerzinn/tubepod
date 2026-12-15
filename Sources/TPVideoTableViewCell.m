#import "TPVideoTableViewCell.h"

@interface TPVideoTableViewCell ()
@property (nonatomic, strong) UIImageView *thumbnailView;
@property (nonatomic, strong) UILabel *playLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *channelLabel;
@property (nonatomic, copy) NSString *representedVideoID;
@property (nonatomic, strong) NSURLSessionDataTask *imageTask;
@end

@implementation TPVideoTableViewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleDefault;
        self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        self.thumbnailView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.thumbnailView.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1.0];
        self.thumbnailView.contentMode = UIViewContentModeScaleAspectFill;
        self.thumbnailView.clipsToBounds = YES;
        self.thumbnailView.layer.cornerRadius = 3.0;
        [self.contentView addSubview:self.thumbnailView];

        self.playLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.playLabel.text = @"▶";
        self.playLabel.textAlignment = NSTextAlignmentCenter;
        self.playLabel.font = [UIFont boldSystemFontOfSize:19.0];
        self.playLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
        [self.thumbnailView addSubview:self.playLabel];

        self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.titleLabel.font = [UIFont boldSystemFontOfSize:14.0];
        self.titleLabel.textColor = [UIColor colorWithWhite:0.12 alpha:1.0];
        self.titleLabel.numberOfLines = 2;
        [self.contentView addSubview:self.titleLabel];

        self.channelLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.channelLabel.font = [UIFont systemFontOfSize:12.0];
        self.channelLabel.textColor = [UIColor darkGrayColor];
        self.channelLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:self.channelLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    CGFloat height = self.contentView.bounds.size.height;
    CGFloat thumbHeight = 58.0;
    CGFloat thumbWidth = thumbHeight * 16.0 / 9.0;
    CGFloat thumbY = floor((height - thumbHeight) / 2.0);
    self.thumbnailView.frame = CGRectMake(8.0, thumbY, thumbWidth, thumbHeight);
    self.playLabel.frame = self.thumbnailView.bounds;
    CGFloat textX = CGRectGetMaxX(self.thumbnailView.frame) + 9.0;
    CGFloat textWidth = MAX(40.0, width - textX - 25.0);
    self.titleLabel.frame = CGRectMake(textX, 7.0, textWidth, 42.0);
    self.channelLabel.frame = CGRectMake(textX, 52.0, textWidth, 20.0);
}

- (void)prepareForReuse {
    [super prepareForReuse];
    [self.imageTask cancel];
    self.imageTask = nil;
    self.representedVideoID = nil;
    self.thumbnailView.image = nil;
    self.playLabel.hidden = NO;
    self.titleLabel.text = nil;
    self.channelLabel.text = nil;
}

- (void)configureWithVideo:(NSDictionary *)video {
    [self.imageTask cancel];
    self.imageTask = nil;
    self.representedVideoID = [video[@"videoID"] copy];
    self.titleLabel.text = video[@"title"] ?: @"Vídeo do YouTube";
    self.channelLabel.text = video[@"channelTitle"] ?: @"YouTube";
    self.thumbnailView.image = nil;
    self.playLabel.hidden = NO;

    NSString *address = video[@"thumbnailURL"];
    NSURL *URL = address.length ? [NSURL URLWithString:address] : nil;
    if (!URL || ![URL.scheme.lowercaseString isEqualToString:@"https"]) return;

    NSURLRequest *request = [NSURLRequest requestWithURL:URL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
    __weak typeof(self) weakSelf = self;
    self.imageTask = [[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error || !data.length) return;
        UIImage *image = [UIImage imageWithData:data];
        if (!image) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([weakSelf.representedVideoID isEqualToString:video[@"videoID"]]) {
                weakSelf.thumbnailView.image = image;
                weakSelf.playLabel.hidden = YES;
            }
        });
    }];
    [self.imageTask resume];
}

@end
