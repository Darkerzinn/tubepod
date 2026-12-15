#import "TPBrowseViewController.h"
#import "TPYouTubeLink.h"

@interface TPBrowseViewController ()
@property (nonatomic, copy) NSString *initialQuery;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIWebView *webView;
@property (nonatomic, assign) BOOL isSelectingContent;
@end

@implementation TPBrowseViewController

- (instancetype)initWithQuery:(NSString *)query {
    self = [super init];
    if (self) _initialQuery = [query copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Buscar no YouTube";
    self.view.backgroundColor = [UIColor whiteColor];
    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Pesquisar vídeos";
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.text = self.initialQuery;
    [self.view addSubview:self.searchBar];
    self.webView = [[UIWebView alloc] initWithFrame:CGRectZero];
    self.webView.delegate = self;
    self.webView.scalesPageToFit = YES;
    self.webView.mediaPlaybackRequiresUserAction = YES;
    self.webView.backgroundColor = [UIColor whiteColor];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.webView];
    [self performSearch];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    self.searchBar.frame = CGRectMake(0, 0, width, 48);
    self.webView.frame = CGRectMake(0, 48, width, MAX(0, height - 48));
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self performSearch];
}

- (void)performSearch {
    NSString *query = [self.searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!query.length) return;
    NSURL *url = [TPYouTubeLink searchURLForQuery:query];
    if (url) [self.webView loadRequest:[NSURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30.0]];
}

- (BOOL)webView:(UIWebView *)webView shouldStartLoadWithRequest:(NSURLRequest *)request navigationType:(UIWebViewNavigationType)navigationType {
    (void)navigationType;
    if (self.isSelectingContent) return YES;
    NSString *address = request.URL.absoluteString;
    NSString *videoID = [TPYouTubeLink videoIDFromString:address];
    NSString *playlistID = [TPYouTubeLink playlistIDFromString:address];
    if (videoID || playlistID) {
        self.isSelectingContent = YES;
        NSString *title = videoID ?: @"Playlist do YouTube";
        [self.navigationController popViewControllerAnimated:YES];
        void (^selection)(void) = ^{
            if (self.onSelectContent) self.onSelectContent(videoID, playlistID, title);
        };
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), selection);
        return NO;
    }
    return YES;
}

- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error {
    if (error.code == NSURLErrorCancelled || self.isSelectingContent) return;
    NSLog(@"TubePod busca falhou: %@", error.localizedDescription);
}

@end
