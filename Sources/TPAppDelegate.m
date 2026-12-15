#import "TPAppDelegate.h"
#import "TPHomeViewController.h"

@implementation TPAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    TPHomeViewController *home = [[TPHomeViewController alloc] init];
    self.navigationController = [[UINavigationController alloc] initWithRootViewController:home];
    self.navigationController.navigationBar.barTintColor = [UIColor colorWithRed:0.12 green:0.12 blue:0.14 alpha:1.0];
    self.navigationController.navigationBar.tintColor = [UIColor colorWithRed:0.95 green:0.18 blue:0.20 alpha:1.0];
    self.navigationController.navigationBar.translucent = NO;
    self.navigationController.navigationBar.titleTextAttributes = @{ NSForegroundColorAttributeName: [UIColor whiteColor] };
    self.window.rootViewController = self.navigationController;
    [self.window makeKeyAndVisible];
    return YES;
}

- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return UIInterfaceOrientationMaskAll;
}

@end
