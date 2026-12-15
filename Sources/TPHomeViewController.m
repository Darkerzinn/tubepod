#import "TPHomeViewController.h"
#import "TPBrowseViewController.h"
#import "TPPlayerViewController.h"
#import "TPYouTubeLink.h"
#import "TPYouTubeAPIClient.h"
#import "TPVideoTableViewCell.h"

static NSString * const TPHistoryDefaultsKey = @"TubePod.History.v1";
static NSString * const TPFavoritesDefaultsKey = @"TubePod.Favorites.v1";

@interface TPHomeViewController ()
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UISegmentedControl *listSelector;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSDictionary *> *trendingVideos;
@property (nonatomic, strong) NSDictionary *pendingVideoMetadata;
@property (nonatomic, copy) NSString *trendingPageToken;
@property (nonatomic, assign) BOOL isLoadingTrending;
@property (nonatomic, assign) NSUInteger trendingGeneration;
@end

@implementation TPHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"TubePod";
    self.view.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];
    self.trendingVideos = @[];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Pesquisar vídeos no YouTube";
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.returnKeyType = UIReturnKeySearch;
    [self.view addSubview:self.searchBar];

    self.listSelector = [[UISegmentedControl alloc] initWithItems:@[@"Início", @"Recentes", @"Favoritos"]];
    self.listSelector.selectedSegmentIndex = 0;
    [self.listSelector addTarget:self action:@selector(listChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.listSelector];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = [UIColor darkGrayColor];
    self.statusLabel.text = @"Em alta no Brasil · carregando sugestões…";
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

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(refreshCurrentList)];
    [self updateFrames];
    [self refreshTrendingVideos];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateFrames];
}

- (void)updateFrames {
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    self.searchBar.frame = CGRectMake(0.0, 0.0, width, 46.0);
    self.listSelector.frame = CGRectMake(12.0, 48.0, width - 24.0, 30.0);
    self.statusLabel.frame = CGRectMake(14.0, 82.0, width - 28.0, 32.0);
    self.tableView.frame = CGRectMake(0.0, 114.0, width, MAX(0.0, height - 114.0));
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (NSArray<NSDictionary *> *)historyItems {
    id items = [[NSUserDefaults standardUserDefaults] arrayForKey:TPHistoryDefaultsKey];
    return [items isKindOfClass:[NSArray class]] ? items : @[];
}

- (NSArray<NSDictionary *> *)favoriteItems {
    id items = [[NSUserDefaults standardUserDefaults] arrayForKey:TPFavoritesDefaultsKey];
    return [items isKindOfClass:[NSArray class]] ? items : @[];
}

- (NSArray<NSDictionary *> *)visibleItems {
    if (self.listSelector.selectedSegmentIndex == 1) return [self historyItems];
    if (self.listSelector.selectedSegmentIndex == 2) return [self favoriteItems];
    return self.trendingVideos ?: @[];
}

- (void)listChanged {
    if (self.listSelector.selectedSegmentIndex == 0) {
        self.statusLabel.text = self.trendingVideos.count ? @"Em alta no Brasil" : @"Em alta no Brasil · atualizando sugestões…";
        if (!self.trendingVideos.count && !self.isLoadingTrending) [self refreshTrendingVideos];
    } else if (self.listSelector.selectedSegmentIndex == 1) {
        self.statusLabel.text = @"Vídeos que você abriu recentemente neste aparelho";
    } else {
        self.statusLabel.text = @"Vídeos salvos nos favoritos deste aparelho";
    }
    [self.tableView reloadData];
}

- (void)refreshCurrentList {
    if (self.listSelector.selectedSegmentIndex == 0) {
        [self refreshTrendingVideos];
    } else {
        [self.tableView reloadData];
    }
}

- (void)refreshTrendingVideos {
    self.trendingGeneration++;
    self.trendingVideos = @[];
    self.trendingPageToken = nil;
    self.isLoadingTrending = NO;
    self.statusLabel.text = @"Em alta no Brasil · carregando sugestões…";
    [self.tableView reloadData];
    [self loadNextTrendingPage];
}

- (void)loadNextTrendingPage {
    if (self.isLoadingTrending || self.listSelector.selectedSegmentIndex != 0) return;
    self.isLoadingTrending = YES;
    NSUInteger generation = self.trendingGeneration;
    NSString *pageToken = [self.trendingPageToken copy];
    __weak typeof(self) weakSelf = self;
    [[TPYouTubeAPIClient sharedClient] fetchTrendingVideosWithPageToken:pageToken completion:^(NSArray<NSDictionary *> *videos, NSString *nextPageToken, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || generation != strongSelf.trendingGeneration) return;
        strongSelf.isLoadingTrending = NO;
        if (error) {
            if (strongSelf.listSelector.selectedSegmentIndex == 0) strongSelf.statusLabel.text = error.localizedDescription;
            [strongSelf.tableView reloadData];
            return;
        }
        NSMutableArray *combined = [strongSelf.trendingVideos mutableCopy] ?: [NSMutableArray array];
        NSMutableSet *knownIDs = [NSMutableSet set];
        for (NSDictionary *item in combined) if ([item[@"videoID"] isKindOfClass:[NSString class]]) [knownIDs addObject:item[@"videoID"]];
        for (NSDictionary *item in videos) {
            NSString *videoID = item[@"videoID"];
            if (videoID.length && ![knownIDs containsObject:videoID]) {
                [knownIDs addObject:videoID];
                [combined addObject:item];
            }
        }
        strongSelf.trendingVideos = combined;
        strongSelf.trendingPageToken = nextPageToken;
        if (strongSelf.listSelector.selectedSegmentIndex == 0) strongSelf.statusLabel.text = strongSelf.trendingVideos.count ? @"Em alta no Brasil" : @"Nenhum vídeo popular disponível agora.";
        [strongSelf.tableView reloadData];
    }];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *query = [searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!query.length) {
        [self showMessage:@"Digite o que deseja pesquisar no YouTube."];
        return;
    }
    NSString *videoID = [TPYouTubeLink videoIDFromString:query];
    NSString *playlistID = [TPYouTubeLink playlistIDFromString:query];
    if (videoID || playlistID) {
        [self openContentWithVideoID:videoID playlistID:playlistID title:(videoID ?: @"Playlist do YouTube")];
        return;
    }
    [self pushSearchWithQuery:query];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    searchBar.text = @"";
}

- (void)pushSearchWithQuery:(NSString *)query {
    TPBrowseViewController *browser = [[TPBrowseViewController alloc] initWithQuery:query];
    __weak typeof(self) weakSelf = self;
    browser.onSelectContent = ^(NSString *videoID, NSString *playlistID, NSString *title, NSDictionary *metadata) {
        weakSelf.pendingVideoMetadata = metadata;
        [weakSelf openContentWithVideoID:videoID playlistID:playlistID title:title];
    };
    [self.navigationController pushViewController:browser animated:YES];
}

- (NSString *)contentKeyForVideoID:(NSString *)videoID playlistID:(NSString *)playlistID {
    return videoID.length ? videoID : (playlistID ?: @"");
}

- (NSDictionary *)recordForVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title metadata:(NSDictionary *)metadata {
    NSMutableDictionary *record = [@{
        @"videoID": videoID ?: @"",
        @"playlistID": playlistID ?: @"",
        @"title": title.length ? title : (videoID ?: @"Playlist do YouTube"),
        @"updated": [NSDate date]
    } mutableCopy];
    if ([metadata[@"channelTitle"] isKindOfClass:[NSString class]]) record[@"channelTitle"] = metadata[@"channelTitle"];
    if ([metadata[@"thumbnailURL"] isKindOfClass:[NSString class]]) record[@"thumbnailURL"] = metadata[@"thumbnailURL"];
    return record;
}

- (NSDictionary *)metadataForVideoID:(NSString *)videoID {
    for (NSDictionary *video in self.trendingVideos) if ([video[@"videoID"] isEqualToString:videoID]) return video;
    for (NSDictionary *video in [self historyItems]) if ([video[@"videoID"] isEqualToString:videoID]) return video;
    for (NSDictionary *video in [self favoriteItems]) if ([video[@"videoID"] isEqualToString:videoID]) return video;
    return @{};
}

- (void)saveHistoryVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title metadata:(NSDictionary *)metadata {
    NSMutableArray *items = [[self historyItems] mutableCopy];
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    NSIndexSet *duplicates = [items indexesOfObjectsPassingTest:^BOOL(NSDictionary *item, NSUInteger idx, BOOL *stop) {
        (void)idx; (void)stop;
        return [[self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]] isEqualToString:key];
    }];
    [items removeObjectsAtIndexes:duplicates];
    [items insertObject:[self recordForVideoID:videoID playlistID:playlistID title:title metadata:metadata] atIndex:0];
    if (items.count > 30) [items removeObjectsInRange:NSMakeRange(30, items.count - 30)];
    [[NSUserDefaults standardUserDefaults] setObject:items forKey:TPHistoryDefaultsKey];
    [self.tableView reloadData];
}

- (void)updateTitle:(NSString *)title videoID:(NSString *)videoID playlistID:(NSString *)playlistID {
    if (!title.length) return;
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    for (NSString *defaultsKey in @[TPHistoryDefaultsKey, TPFavoritesDefaultsKey]) {
        NSMutableArray *items = [[[NSUserDefaults standardUserDefaults] arrayForKey:defaultsKey] mutableCopy];
        if (!items) continue;
        for (NSUInteger index = 0; index < items.count; index++) {
            NSDictionary *item = items[index];
            if ([[self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]] isEqualToString:key]) {
                NSMutableDictionary *updated = [item mutableCopy];
                updated[@"title"] = title;
                items[index] = updated;
            }
        }
        [[NSUserDefaults standardUserDefaults] setObject:items forKey:defaultsKey];
    }
    [self.tableView reloadData];
}

- (BOOL)isFavoriteVideoID:(NSString *)videoID playlistID:(NSString *)playlistID {
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    for (NSDictionary *item in [self favoriteItems]) {
        if ([[self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]] isEqualToString:key]) return YES;
    }
    return NO;
}

- (void)setFavorite:(BOOL)favorite videoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    NSMutableArray *items = [[self favoriteItems] mutableCopy];
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    NSIndexSet *matches = [items indexesOfObjectsPassingTest:^BOOL(NSDictionary *item, NSUInteger idx, BOOL *stop) {
        (void)idx; (void)stop;
        return [[self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]] isEqualToString:key];
    }];
    [items removeObjectsAtIndexes:matches];
    if (favorite) {
        NSDictionary *metadata = videoID.length ? [self metadataForVideoID:videoID] : @{};
        [items insertObject:[self recordForVideoID:videoID playlistID:playlistID title:title metadata:metadata] atIndex:0];
        if (items.count > 50) [items removeObjectsInRange:NSMakeRange(50, items.count - 50)];
    }
    [[NSUserDefaults standardUserDefaults] setObject:items forKey:TPFavoritesDefaultsKey];
    [self.tableView reloadData];
}

- (void)openContentWithVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    if (!videoID.length && !playlistID.length) {
        [self showMessage:@"Esse conteúdo não é compatível com o player do TubePod."];
        return;
    }
    NSDictionary *metadata = videoID.length ? (self.pendingVideoMetadata ?: [self metadataForVideoID:videoID]) : @{};
    self.pendingVideoMetadata = nil;
    [self saveHistoryVideoID:videoID playlistID:playlistID title:title metadata:metadata];
    BOOL favorite = [self isFavoriteVideoID:videoID playlistID:playlistID];
    TPPlayerViewController *player = [[TPPlayerViewController alloc] initWithVideoID:videoID playlistID:playlistID title:title favorite:favorite];
    __weak typeof(self) weakSelf = self;
    player.onTitleUpdate = ^(NSString *updatedTitle) {
        [weakSelf updateTitle:updatedTitle videoID:videoID playlistID:playlistID];
    };
    player.onFavoriteChange = ^(BOOL isFavorite, NSString *updatedTitle) {
        [weakSelf setFavorite:isFavorite videoID:videoID playlistID:playlistID title:updatedTitle];
    };
    [self.navigationController pushViewController:player animated:YES];
}

- (void)showMessage:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"TubePod" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSArray *items = [self visibleItems];
    if (items.count) return items.count;
    return self.listSelector.selectedSegmentIndex == 0 ? 0 : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray *items = [self visibleItems];
    if (!items.count) {
        static NSString * const emptyCellID = @"TubePodEmptyCell";
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:emptyCellID];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:emptyCellID];
        cell.textLabel.text = self.listSelector.selectedSegmentIndex == 1 ? @"Nenhum vídeo recente" : @"Nenhum favorito salvo";
        cell.detailTextLabel.text = @"Abra um vídeo para começar";
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }
    TPVideoTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"TubePodVideoCell" forIndexPath:indexPath];
    [cell configureWithVideo:items[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *items = [self visibleItems];
    if (indexPath.row >= items.count) return;
    NSDictionary *item = items[indexPath.row];
    [self openContentWithVideoID:item[@"videoID"] playlistID:item[@"playlistID"] title:item[@"title"]];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView != self.tableView || self.listSelector.selectedSegmentIndex != 0 || self.isLoadingTrending || !self.trendingPageToken.length) return;
    CGFloat distanceToBottom = scrollView.contentSize.height - (scrollView.contentOffset.y + scrollView.bounds.size.height);
    if (distanceToBottom < 180.0) [self loadNextTrendingPage];
}

- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }

@end
