/*
 *  Copyright (c) 2019-2022 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/TwinmeNavigationController.h>

#import <Twinme/TLSpace.h>
#import <Twinme/TLTwinmeContext.h>

#import "SpaceSetting.h"

#import <TwinmeCommon/Design.h>

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/TwinmeApplication.h>

//
// Interface: TwinmeNavigationController ()
//

@interface TwinmeNavigationController () <UINavigationControllerDelegate, UINavigationBarDelegate>

@end

//
// Implementation: TwinmeNavigationController
//

@implementation TwinmeNavigationController

- (instancetype)initWithRootViewController:(UIViewController *)rootViewController {
    
    self = [super initWithRootViewController:rootViewController];
    
    self.interactivePopGestureRecognizer.enabled = YES;
    
    [self setModalPresentationStyle:UIModalPresentationFullScreen];
    
    return self;
}

- (void)viewDidLoad {
    
    [super viewDidLoad];
    
    [self setNavigationBarStyle];
}

- (void)viewWillAppear:(BOOL)animated {
    
    [super viewWillAppear:animated];
    
    [self setNavigationBarStyle];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    
    if (mainViewController.space) {
        TLSpaceSettings *spaceSettings = mainViewController.space.settings;
        if ([mainViewController.space.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
            spaceSettings = delegate.twinmeContext.defaultSpaceSettings;
        }
        
        if ([[spaceSettings getStringWithName:PROPERTY_DISPLAY_MODE defaultValue:[NSString stringWithFormat:@"%d",DisplayModeSystem]]intValue] == DisplayModeSystem) {
            [Design setupColors:DisplayModeSystem];
        }
    }
    
    [self setNavigationBarStyle];
}

- (void)setNavigationBarStyle {
    
    [self updateNavigationBar:Design.NAVIGATION_BAR_BACKGROUND_COLOR];
}

- (void)setNavigationBarStyle:(UIColor *)backgroundColor {
 
    [self updateNavigationBar:backgroundColor];
}

- (void)updateNavigationBar:(UIColor *)backgroundColor {
    
    UINavigationBarAppearance *navBarAppearance = [self.navigationBar standardAppearance];
    UIColor *tintColor = [UIColor whiteColor];
    if (@available(iOS 26.0, *)) {
        [navBarAppearance configureWithTransparentBackground];
        navBarAppearance.backgroundColor = [UIColor clearColor];
        tintColor = Design.BLACK_COLOR;
        self.navigationBar.translucent = YES;
    } else {
        [navBarAppearance configureWithOpaqueBackground];
        navBarAppearance.backgroundColor = backgroundColor;
    }
    
    navBarAppearance.titleTextAttributes = @{NSFontAttributeName: Design.FONT_BOLD34, NSForegroundColorAttributeName: tintColor};
    navBarAppearance.largeTitleTextAttributes = @{NSFontAttributeName: Design.FONT_BOLD68, NSForegroundColorAttributeName: tintColor};
    navBarAppearance.shadowColor = [UIColor clearColor];
    
    NSDictionary *buttonAttributes = @{
        NSFontAttributeName: Design.FONT_BOLD36,
        NSForegroundColorAttributeName: tintColor
    };

    UIBarButtonItemAppearance *buttonAppearance = [[UIBarButtonItemAppearance alloc] initWithStyle:UIBarButtonItemStylePlain];
    buttonAppearance.normal.titleTextAttributes = buttonAttributes;
    buttonAppearance.highlighted.titleTextAttributes = buttonAttributes;
    buttonAppearance.disabled.titleTextAttributes = @{
        NSFontAttributeName: Design.FONT_BOLD36,
        NSForegroundColorAttributeName: [tintColor colorWithAlphaComponent:0.5]
    };

    navBarAppearance.buttonAppearance = buttonAppearance;
    navBarAppearance.backButtonAppearance = buttonAppearance;
    navBarAppearance.doneButtonAppearance = buttonAppearance;
    
    self.navigationBar.standardAppearance = navBarAppearance;
    self.navigationBar.scrollEdgeAppearance = navBarAppearance;
    self.navigationBar.compactAppearance = navBarAppearance;
    self.navigationBar.tintColor = tintColor;
}

@end
