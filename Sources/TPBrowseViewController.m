#import "TPBrowseViewController.h"
#import "TPYouTubeAPIClient.h"
#import "TPVideoTableViewCell.h"
#import "TPYouTubeLink.h"

@interface TPBrowseViewController ()
@property (nonatomic, copy) NSString *initialQuery;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIActivityIndicatorView *loadingIndicator;
@property (nonatomic, strong) NSArray<NSDictionary *> *results;
@property (nonatomic, copy) NSString *nextPageToken;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) BOOL isSelectingContent;
@property (nonatomic, assign) NSUInteger requestGeneration;
@end

@implementation TPBrowseViewController

- (instancetype)initWithQuery:(NSString *)query {
    self = [super init];
    if (self) {
        _initialQuery = [query copy];
        _results = @[];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Buscar vídeos";
    self.view.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Pesquisar no YouTube";
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.returnKeyType = UIReturnKeySearch;
    self.searchBar.text = self.initialQuery;
    [self.view addSubview:self.searchBar];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = [UIColor darkGrayColor];
    self.statusLabel.text = @"Resultados públicos do YouTube";
    self.statusLabel.numberOfLines = 2;
    [self.view addSubview:self.statusLabel];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.rowHeight = 82.0;
    self.tableView.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.tableView registerClass:[TPVideoTableViewCell class] forCellReuseIdentifier:@"TubePodVideoCell"];
    [self.view addSubview:self.tableView];

    self.loadingIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.loadingIndicator.hidesWhenStopped = YES;
    [self.loadingIndicator startAnimating];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.loadingIndicator];
    [self updateFrames];
    if (self.initialQuery.length) [self performSearch];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateFrames];
}

- (void)updateFrames {
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    self.searchBar.frame = CGRectMake(0.0, 0.0, width, 46.0);
    self.statusLabel.frame = CGRectMake(12.0, 46.0, width - 24.0, 34.0);
    self.tableView.frame = CGRectMake(0.0, 82.0, width, MAX(0.0, height - 82.0));
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self performSearch];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    searchBar.text = @"";
    self.results = @[];
    self.nextPageToken = nil;
    self.statusLabel.text = @"Digite os termos para pesquisar vídeos.";
    [self.tableView reloadData];
}

- (void)performSearch {
    NSString *query = [self.searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!query.length) {
        self.statusLabel.text = @"Digite os termos para pesquisar vídeos.";
        return;
    }
    NSString *videoID = [TPYouTubeLink videoIDFromString:query];
    if (videoID) {
        [self selectVideoID:videoID title:videoID metadata:nil];
        return;
    }

    self.requestGeneration++;
    self.results = @[];
    self.nextPageToken = nil;
    self.isLoading = NO;
    self.statusLabel.text = @"Pesquisando vídeos…";
    [self.loadingIndicator startAnimating];
    [self.tableView reloadData];
    NSUInteger generation = self.requestGeneration;
    __weak typeof(self) weakSelf = self;
    [[TPYouTubeAPIClient sharedClient] searchVideosForQuery:query pageToken:nil completion:^(NSArray<NSDictionary *> *videos, NSString *nextPageToken, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || generation != strongSelf.requestGeneration || strongSelf.isSelectingContent) return;
        strongSelf.isLoading = NO;
        strongSelf.results = videos ?: @[];
        strongSelf.nextPageToken = nextPageToken;
        [strongSelf.loadingIndicator stopAnimating];
        if (error) strongSelf.statusLabel.text = error.localizedDescription;
        else if (!strongSelf.results.count) strongSelf.statusLabel.text = @"Nenhum vídeo encontrado para essa pesquisa.";
        else strongSelf.statusLabel.text = [NSString stringWithFormat:@"%lu vídeos · toque em um para assistir", (unsigned long)strongSelf.results.count];
        [strongSelf.tableView reloadData];
    }];
}

- (void)loadNextPage {
    if (self.isLoading || !self.nextPageToken.length || self.isSelectingContent) return;
    self.isLoading = YES;
    [self.loadingIndicator startAnimating];
    NSUInteger generation = self.requestGeneration;
    NSString *query = [self.searchBar.text copy];
    NSString *pageToken = [self.nextPageToken copy];
    __weak typeof(self) weakSelf = self;
    [[TPYouTubeAPIClient sharedClient] searchVideosForQuery:query pageToken:pageToken completion:^(NSArray<NSDictionary *> *videos, NSString *nextPageToken, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || generation != strongSelf.requestGeneration || strongSelf.isSelectingContent) return;
        strongSelf.isLoading = NO;
        [strongSelf.loadingIndicator stopAnimating];
        if (error) {
            strongSelf.statusLabel.text = error.localizedDescription;
            return;
        }
        NSMutableArray *allResults = [strongSelf.results mutableCopy];
        [allResults addObjectsFromArray:videos ?: @[]];
        strongSelf.results = allResults;
        strongSelf.nextPageToken = nextPageToken;
        strongSelf.statusLabel.text = [NSString stringWithFormat:@"%lu vídeos · toque em um para assistir", (unsigned long)strongSelf.results.count];
        [strongSelf.tableView reloadData];
    }];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView != self.tableView || !self.nextPageToken.length || self.isLoading) return;
    CGFloat distanceToBottom = scrollView.contentSize.height - (scrollView.contentOffset.y + scrollView.bounds.size.height);
    if (distanceToBottom < 180.0) [self loadNextPage];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.results.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    TPVideoTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"TubePodVideoCell" forIndexPath:indexPath];
    [cell configureWithVideo:self.results[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *video = self.results[indexPath.row];
    [self selectVideoID:video[@"videoID"] title:video[@"title"] metadata:video];
}

- (void)selectVideoID:(NSString *)videoID title:(NSString *)title metadata:(NSDictionary *)metadata {
    if (!videoID.length || self.isSelectingContent) return;
    self.isSelectingContent = YES;
    void (^selection)(void) = ^{
        if (self.onSelectContent) self.onSelectContent(videoID, nil, title.length ? title : videoID, metadata ?: @{});
    };
    [self.navigationController popViewControllerAnimated:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.30 * NSEC_PER_SEC)), dispatch_get_main_queue(), selection);
}

- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }

@end
