/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Utils/NSString+Utils.h>

#import "UISideMenuItem.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#undef LOG_TAG
#define LOG_TAG @"UISideMenuItem"

//
// Implementation: UISideMenuItem
//

@implementation UISideMenuItem

- (nonnull instancetype)initWithType:(SideMenuItemType)sideMenuItemType {
    DDLogVerbose(@"%@ initWithType: %ld", LOG_TAG, (long)sideMenuItemType);

    self = [super init];
    
    if (self) {
        _sideMenuItemType = sideMenuItemType;
        [self initTitle];
    }
    
    return self;
}

- (void)initTitle {
    DDLogVerbose(@"%@ initTitle", LOG_TAG);
    
    switch (self.sideMenuItemType) {
        case SideMenuItemTypeAppearance:
            _title = TwinmeLocalizedString(@"application_appearance", nil);
            _image = [UIImage imageNamed:@"PremiumSpaceIcon2"];
            break;
            
        case SideMenuItemTypeMessages:
            _title = TwinmeLocalizedString(@"conversations_view_title", nil);
            _image = [UIImage imageNamed:@"CallChatIcon"];
            break;
            
        case SideMenuItemTypeSoundsEffects:
            _title = TwinmeLocalizedString(@"settings_view_sounds_and_effects_title", nil);
            _image = [UIImage imageNamed:@"StreamingAudio"];
            break;
            
        case SideMenuItemTypeNotifications:
            _title = TwinmeLocalizedString(@"application_notifications", nil);
            _image = [UIImage imageNamed:@"NotificationsIcon"];
            break;
            
        case SideMenuItemTypePrivacy:
            _title = TwinmeLocalizedString(@"privacy_view_title", nil);
            _image = [UIImage imageNamed:@"PremiumPrivacyIcon1"];
            break;
                        
        case SideMenuItemTypeAdvanced:
            _title = TwinmeLocalizedString(@"settings_advanced_view_title", nil);
            _image = [UIImage imageNamed:@"SettingsIcon"];
            break;
            
        case SideMenuItemTypeSubscription:
            _title = TwinmeLocalizedString(@"in_app_subscription_view_subscription_title", nil);
            _image = [UIImage imageNamed:@"PremiumServicesIcon"];
            break;
            
        case SideMenuItemTypeHelp:
            _title = TwinmeLocalizedString(@"navigation_view_help", nil);
            _image = [UIImage imageNamed:@"FAQIcon"];
            break;
            
        case SideMenuItemTypeAccount:
            _title = TwinmeLocalizedString(@"account_view_title", nil);
            _image = [UIImage imageNamed:@"ProfileIcon"];
            break;
            
        case SideMenuItemTypeDiagnostics:
            _title = TwinmeLocalizedString(@"diagnostics_view_title", nil);
            _image = [UIImage imageNamed:@"BlogIcon"];
            break;
            
        case SideMenuItemTypeAbout:
            _title = TwinmeLocalizedString(@"navigation_view_about_twinme", nil);
            _image = [UIImage imageNamed:@"OnboardingInfoIcon"];
            break;
            
        case SideMenuItemTypePremium:
            _title = TwinmeLocalizedString(@"migration_twinme_plus_view_premium_title", nil);
            _image = [UIImage imageNamed:@"PlaceholderLogo"];
            break;            
    }
}

@end
