#import "TPPlayerViewController.h"
#import "TPYouTubeLink.h"
#import "YTPlayerView.h"
#import <math.h>

@interface TPPlayerViewController () <YTPlayerViewDelegate>
@property (nonatomic, copy) NSString *videoID;
@property (nonatomic, copy) NSString *playlistID;
@property (nonatomic, copy) NSString *videoTitle;
@property (nonatomic, assign) BOOL favorite;
@property (nonatomic, assign) BOOL isPlaying;
@property (nonatomic, assign) float lastDisplayedTime;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) YTPlayerView *playerView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *playPauseButton;
@property (nonatomic, strong) UIBarButtonItem *favoriteButton;
@end

@implementation TPPlayerViewController

- (instancetype)initWithVideoID:(NSString *)videoID playlistID:(NSString *)playlistID title:(NSString *)title favorite:(BOOL)favorite {
    self = [super init];
    if (self) {
        _videoID = [videoID copy];
        _playlistID = [playlistID copy];
        _videoTitle = [title copy] ?: @"Vídeo do YouTube";
        _favorite = favorite;
        _isPlaying = NO;
        _lastDisplayedTime = -1.0f;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"TubePod";
    self.view.backgroundColor = [UIColor colorWithRed:0.07 green:0.07 blue:0.08 alpha:1.0];
    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.backgroundColor = self.view.backgroundColor;
    [self.view addSubview:self.scrollView];

    self.playerView = [[YTPlayerView alloc] initWithFrame:CGRectZero];
    self.playerView.delegate = self;
    [self.scrollView addSubview:self.playerView];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    self.titleLabel.textColor = [UIColor whiteColor];
    self.titleLabel.numberOfLines = 2;
    self.titleLabel.text = self.videoTitle;
    [self.scrollView addSubview:self.titleLabel];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:13.0];
    self.statusLabel.textColor = [UIColor colorWithWhite:0.78 alpha:1.0];
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.text = @"Conectando ao player do YouTube…";
    [self.scrollView addSubview:self.statusLabel];

    self.playPauseButton = [self buttonWithTitle:@"Reproduzir" action:@selector(togglePlayback)];
    [self.scrollView addSubview:self.playPauseButton];
    UIButton *backButton = [self buttonWithTitle:@"−10 s" action:@selector(seekBackward)];
    UIButton *forwardButton = [self buttonWithTitle:@"+10 s" action:@selector(seekForward)];
    [self.scrollView addSubview:backButton];
    [self.scrollView addSubview:forwardButton];
    UIButton *openButton = [self buttonWithTitle:@"Abrir no YouTube" action:@selector(openInYouTube)];
    [self.scrollView addSubview:openButton];
    self.favoriteButton = [[UIBarButtonItem alloc] initWithTitle:(self.favorite ? @"★" : @"☆") style:UIBarButtonItemStylePlain target:self action:@selector(toggleFavorite)];
    self.navigationItem.rightBarButtonItem = self.favoriteButton;

    backButton.tag = 1001;
    forwardButton.tag = 1002;
    openButton.tag = 1003;

    NSDictionary *playerVars = @{
        @"playsinline": @1,
        @"controls": @1,
        @"fs": @1,
        @"rel": @0,
        @"hl": @"pt-BR"
    };
    [self updateFrames];
    BOOL loaded = self.playlistID.length ? [self.playerView loadWithPlaylistId:self.playlistID playerVars:playerVars] : [self.playerView loadWithVideoId:self.videoID playerVars:playerVars];
    if (!loaded) self.statusLabel.text = @"Não foi possível iniciar o player. Confira o link e a conexão.";
}

- (UIButton *)buttonWithTitle:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont boldSystemFontOfSize:14.0];
    button.backgroundColor = [UIColor colorWithRed:0.19 green:0.19 blue:0.21 alpha:1.0];
    button.layer.cornerRadius = 7.0;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.scrollView.frame = self.view.bounds;
    [self updateFrames];
}

- (void)updateFrames {
    if (!self.scrollView || !self.playerView) return;
    CGFloat width = self.view.bounds.size.width;
    CGFloat playerHeight = MAX(200.0, width * 9.0 / 16.0);
    self.playerView.frame = CGRectMake(0, 0, width, playerHeight);
    CGFloat margin = 16.0;
    self.titleLabel.frame = CGRectMake(margin, playerHeight + 12.0, width - margin * 2.0, 44.0);
    self.statusLabel.frame = CGRectMake(margin, playerHeight + 58.0, width - margin * 2.0, 32.0);
    CGFloat buttonsY = playerHeight + 96.0;
    CGFloat gap = 8.0;
    CGFloat buttonWidth = (width - margin * 2.0 - gap * 2.0) / 3.0;
    for (UIView *subview in self.scrollView.subviews) {
        if (![subview isKindOfClass:[UIButton class]]) continue;
        UIButton *button = (UIButton *)subview;
        if (button.tag == 1001) button.frame = CGRectMake(margin, buttonsY, buttonWidth, 46.0);
        else if (button == self.playPauseButton) button.frame = CGRectMake(margin + buttonWidth + gap, buttonsY, buttonWidth, 46.0);
        else if (button.tag == 1002) button.frame = CGRectMake(margin + (buttonWidth + gap) * 2.0, buttonsY, buttonWidth, 46.0);
        else if (button.tag == 1003) button.frame = CGRectMake(margin, buttonsY + 58.0, width - margin * 2.0, 44.0);
    }
    self.scrollView.contentSize = CGSizeMake(width, buttonsY + 116.0);
}

- (void)togglePlayback {
    if (self.isPlaying) [self.playerView pauseVideo];
    else [self.playerView playVideo];
}

- (void)seekBackward {
    __weak typeof(self) weakSelf = self;
    [self.playerView currentTime:^(float result, NSError *error) {
        if (!error) [weakSelf.playerView seekToSeconds:MAX(0.0f, result - 10.0f) allowSeekAhead:YES];
    }];
}

- (void)seekForward {
    __weak typeof(self) weakSelf = self;
    [self.playerView currentTime:^(float result, NSError *error) {
        if (!error) [weakSelf.playerView seekToSeconds:result + 10.0f allowSeekAhead:YES];
    }];
}

- (void)toggleFavorite {
    self.favorite = !self.favorite;
    self.favoriteButton.title = self.favorite ? @"★" : @"☆";
    if (self.onFavoriteChange) self.onFavoriteChange(self.favorite, self.videoTitle);
}

- (void)openInYouTube {
    NSURL *url = self.videoID.length ? [TPYouTubeLink watchURLForVideoID:self.videoID] : [NSURL URLWithString:[NSString stringWithFormat:@"https://www.youtube.com/playlist?list=%@", self.playlistID]];
    if (url) [[UIApplication sharedApplication] openURL:url];
}

- (void)playerViewDidBecomeReady:(YTPlayerView *)playerView {
    self.statusLabel.text = @"Pronto · use o botão de tela cheia do player para ampliar";
    __weak typeof(self) weakSelf = self;
    [playerView.webView evaluateJavaScript:@"player.getVideoData().title" completionHandler:^(id result, NSError *error) {
        if ([result isKindOfClass:[NSString class]] && [result length]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                weakSelf.videoTitle = result;
                weakSelf.titleLabel.text = result;
                if (weakSelf.onTitleUpdate) weakSelf.onTitleUpdate(result);
            });
        }
    }];
}

- (void)playerView:(YTPlayerView *)playerView didChangeToState:(YTPlayerState)state {
    if (state == kYTPlayerStatePlaying) {
        self.isPlaying = YES;
        [self.playPauseButton setTitle:@"Pausar" forState:UIControlStateNormal];
        self.statusLabel.text = @"Reproduzindo";
    } else if (state == kYTPlayerStatePaused) {
        self.isPlaying = NO;
        [self.playPauseButton setTitle:@"Reproduzir" forState:UIControlStateNormal];
        self.statusLabel.text = @"Pausado";
    } else if (state == kYTPlayerStateBuffering) {
        self.statusLabel.text = @"Carregando vídeo…";
    } else if (state == kYTPlayerStateEnded) {
        self.isPlaying = NO;
        [self.playPauseButton setTitle:@"Reproduzir" forState:UIControlStateNormal];
        self.statusLabel.text = @"Vídeo finalizado";
    }
}

- (void)playerView:(YTPlayerView *)playerView didPlayTime:(float)playTime {
    if (self.lastDisplayedTime < 0 || fabsf(playTime - self.lastDisplayedTime) >= 1.0f) {
        self.lastDisplayedTime = playTime;
        NSInteger seconds = (NSInteger)playTime;
        self.statusLabel.text = [NSString stringWithFormat:@"Reproduzindo · %ld:%02ld", (long)(seconds / 60), (long)(seconds % 60)];
    }
}

- (void)playerView:(YTPlayerView *)playerView receivedError:(YTPlayerError)error {
    self.isPlaying = NO;
    [self.playPauseButton setTitle:@"Reproduzir" forState:UIControlStateNormal];
    if (error == kYTPlayerErrorNotEmbeddable) self.statusLabel.text = @"Este vídeo não permite reprodução incorporada.";
    else if (error == kYTPlayerErrorVideoNotFound) self.statusLabel.text = @"Vídeo não encontrado ou indisponível.";
    else self.statusLabel.text = @"Falha ao conectar. Confira a rede ou abra no YouTube.";
}

- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }

@end
