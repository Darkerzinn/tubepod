#import "TPHomeViewController.h"
#import "TPBrowseViewController.h"
#import "TPPlayerViewController.h"
#import "TPYouTubeLink.h"

static NSString * const TPHistoryDefaultsKey = @"TubePod.History.v1";
static NSString * const TPFavoritesDefaultsKey = @"TubePod.Favorites.v1";

@interface TPHomeViewController ()
@property (nonatomic, strong) UILabel *headingLabel;
@property (nonatomic, strong) UILabel *descriptionLabel;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *openButton;
@property (nonatomic, strong) UIButton *searchButton;
@property (nonatomic, strong) UISegmentedControl *listSelector;
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation TPHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"TubePod";
    self.view.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];

    self.headingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.headingLabel.text = @"YouTube no seu iPod";
    self.headingLabel.font = [UIFont boldSystemFontOfSize:22.0];
    self.headingLabel.textColor = [UIColor colorWithWhite:0.10 alpha:1.0];
    [self.view addSubview:self.headingLabel];

    self.descriptionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.descriptionLabel.text = @"Cole um link ou ID, ou pesquise vídeos no YouTube.";
    self.descriptionLabel.font = [UIFont systemFontOfSize:14.0];
    self.descriptionLabel.textColor = [UIColor darkGrayColor];
    self.descriptionLabel.numberOfLines = 2;
    [self.view addSubview:self.descriptionLabel];

    self.inputField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.inputField.borderStyle = UITextBorderStyleRoundedRect;
    self.inputField.backgroundColor = [UIColor whiteColor];
    self.inputField.placeholder = @"Link do YouTube, ID ou busca";
    self.inputField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.inputField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.inputField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.inputField.returnKeyType = UIReturnKeyGo;
    self.inputField.delegate = self;
    [self.view addSubview:self.inputField];

    self.openButton = [self buttonWithTitle:@"Abrir vídeo / pesquisar" primary:YES action:@selector(openInputContent)];
    self.searchButton = [self buttonWithTitle:@"Buscar no YouTube" primary:NO action:@selector(openSearchPage)];
    [self.view addSubview:self.openButton];
    [self.view addSubview:self.searchButton];

    self.listSelector = [[UISegmentedControl alloc] initWithItems:@[@"Recentes", @"Favoritos"]];
    self.listSelector.selectedSegmentIndex = 0;
    [self.listSelector addTarget:self action:@selector(listChanged) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:self.listSelector];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.rowHeight = 58.0;
    self.tableView.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.tableView];
}

- (UIButton *)buttonWithTitle:(NSString *)title primary:(BOOL)primary action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:primary ? [UIColor whiteColor] : [UIColor colorWithRed:0.80 green:0.10 blue:0.13 alpha:1.0] forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont boldSystemFontOfSize:15.0];
    button.backgroundColor = primary ? [UIColor colorWithRed:0.84 green:0.08 blue:0.12 alpha:1.0] : [UIColor whiteColor];
    button.layer.cornerRadius = 7.0;
    button.layer.borderWidth = primary ? 0.0 : 1.0;
    button.layer.borderColor = [UIColor colorWithRed:0.84 green:0.08 blue:0.12 alpha:0.35].CGColor;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    BOOL compact = height < 400.0;
    CGFloat margin = 16.0;
    CGFloat headingY = compact ? 8.0 : 14.0;
    self.headingLabel.frame = CGRectMake(margin, headingY, width - margin * 2.0, 28.0);
    self.descriptionLabel.frame = CGRectMake(margin, headingY + 30.0, width - margin * 2.0, compact ? 28.0 : 36.0);
    CGFloat fieldY = compact ? 66.0 : 91.0;
    self.inputField.frame = CGRectMake(margin, fieldY, width - margin * 2.0, 44.0);
    self.openButton.frame = CGRectMake(margin, fieldY + 53.0, width - margin * 2.0, 44.0);
    self.searchButton.frame = CGRectMake(margin, fieldY + 105.0, width - margin * 2.0, 40.0);
    CGFloat segmentedY = compact ? 215.0 : 258.0;
    self.listSelector.frame = CGRectMake(margin, segmentedY, width - margin * 2.0, 30.0);
    CGFloat tableY = segmentedY + 35.0;
    self.tableView.frame = CGRectMake(0, tableY, width, MAX(0.0, height - tableY));
}

- (NSArray *)historyItems {
    NSArray *items = [[NSUserDefaults standardUserDefaults] arrayForKey:TPHistoryDefaultsKey];
    return [items isKindOfClass:[NSArray class]] ? items : @[];
}

- (NSArray *)favoriteItems {
    NSArray *items = [[NSUserDefaults standardUserDefaults] arrayForKey:TPFavoritesDefaultsKey];
    return [items isKindOfClass:[NSArray class]] ? items : @[];
}

- (NSArray *)visibleItems {
    return self.listSelector.selectedSegmentIndex == 1 ? [self favoriteItems] : [self historyItems];
}

- (void)listChanged {
    [self.tableView reloadData];
}

- (void)openInputContent {
    [self.inputField resignFirstResponder];
    NSString *input = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!input.length) {
        [self showMessage:@"Digite um link, um ID ou os termos para pesquisar."];
        return;
    }
    NSString *videoID = [TPYouTubeLink videoIDFromString:input];
    NSString *playlistID = [TPYouTubeLink playlistIDFromString:input];
    if (videoID || playlistID) {
        [self openContentWithVideoID:videoID playlistID:playlistID title:(videoID ?: @"Playlist do YouTube")];
    } else {
        [self pushSearchWithQuery:input];
    }
}

- (void)openSearchPage {
    [self.inputField resignFirstResponder];
    NSString *query = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!query.length) {
        [self showMessage:@"Digite o que deseja pesquisar no YouTube." ];
        return;
    }
    [self pushSearchWithQuery:query];
}

- (void)pushSearchWithQuery:(NSString *)query {
    TPBrowseViewController *browser = [[TPBrowseViewController alloc] initWithQuery:query];
    __weak typeof(self) weakSelf = self;
    browser.onSelectContent = ^(NSString *videoID, NSString *playlistID, NSString *title) {
        [weakSelf openContentWithVideoID:videoID playlistID:playlistID title:title];
    };
    [self.navigationController pushViewController:browser animated:YES];
}

- (NSString *)contentKeyForVideoID:(NSString *)videoID playlistID:(NSString *)playlistID {
    return videoID.length ? videoID : playlistID;
}

- (NSDictionary *)recordForVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    return @{
        @"videoID": videoID ?: @"",
        @"playlistID": playlistID ?: @"",
        @"title": title.length ? title : (videoID ?: @"Playlist do YouTube"),
        @"updated": [NSDate date]
    };
}

- (void)saveHistoryVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    NSMutableArray *items = [[self historyItems] mutableCopy];
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    NSIndexSet *duplicates = [items indexesOfObjectsPassingTest:^BOOL(NSDictionary *item, NSUInteger idx, BOOL *stop) {
        return [[self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]] isEqualToString:key];
    }];
    [items removeObjectsAtIndexes:duplicates];
    [items insertObject:[self recordForVideoID:videoID playlistID:playlistID title:title] atIndex:0];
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
        for (NSUInteger i = 0; i < items.count; i++) {
            NSDictionary *item = items[i];
            NSString *itemKey = [self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]];
            if ([itemKey isEqualToString:key]) {
                NSMutableDictionary *updated = [item mutableCopy];
                updated[@"title"] = title;
                items[i] = updated;
            }
        }
        [[NSUserDefaults standardUserDefaults] setObject:items forKey:defaultsKey];
    }
    [self.tableView reloadData];
}

- (BOOL)isFavoriteVideoID:(NSString *)videoID playlistID:(NSString *)playlistID {
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    for (NSDictionary *item in [self favoriteItems]) {
        NSString *itemKey = [self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]];
        if ([itemKey isEqualToString:key]) return YES;
    }
    return NO;
}

- (void)setFavorite:(BOOL)favorite videoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    NSMutableArray *items = [[self favoriteItems] mutableCopy];
    NSString *key = [self contentKeyForVideoID:videoID playlistID:playlistID];
    NSIndexSet *matches = [items indexesOfObjectsPassingTest:^BOOL(NSDictionary *item, NSUInteger idx, BOOL *stop) {
        NSString *itemKey = [self contentKeyForVideoID:item[@"videoID"] playlistID:item[@"playlistID"]];
        return [itemKey isEqualToString:key];
    }];
    [items removeObjectsAtIndexes:matches];
    if (favorite) {
        [items insertObject:[self recordForVideoID:videoID playlistID:playlistID title:title] atIndex:0];
        if (items.count > 50) [items removeObjectsInRange:NSMakeRange(50, items.count - 50)];
    }
    [[NSUserDefaults standardUserDefaults] setObject:items forKey:TPFavoritesDefaultsKey];
    [self.tableView reloadData];
}

- (void)openContentWithVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title {
    if (!videoID.length && !playlistID.length) {
        [self showMessage:@"Esse link não contém um vídeo ou uma playlist compatível." ];
        return;
    }
    [self saveHistoryVideoID:videoID playlistID:playlistID title:title];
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

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self openInputContent];
    return YES;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSArray *items = [self visibleItems];
    return items.count ? items.count : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const cellID = @"TubePodContentCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellID];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellID];
    NSArray *items = [self visibleItems];
    if (!items.count) {
        cell.textLabel.text = self.listSelector.selectedSegmentIndex == 1 ? @"Nenhum favorito salvo" : @"Nenhum vídeo recente";
        cell.detailTextLabel.text = @"Abra um vídeo para começar";
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        NSDictionary *item = items[indexPath.row];
        cell.textLabel.text = item[@"title"] ?: @"Vídeo do YouTube";
        cell.detailTextLabel.text = [item[@"videoID"] length] ? [NSString stringWithFormat:@"ID: %@", item[@"videoID"]] : [NSString stringWithFormat:@"Playlist: %@", item[@"playlistID"]];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *items = [self visibleItems];
    if (indexPath.row >= items.count) return;
    NSDictionary *item = items[indexPath.row];
    [self openContentWithVideoID:item[@"videoID"] playlistID:item[@"playlistID"] title:item[@"title"]];
}

- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }

@end
