/*
 *  Copyright (c) 2019-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 *   Romain Kolb (romain.kolb@skyrock.com)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLConversationService.h>

#import <Twinme/TLContact.h>
#import <Twinme/TLSchedule.h>
#import <Twinme/TLGroup.h>
#import <Twinme/TLCallReceiver.h>
#import <Twinme/TLSpace.h>

#import <Utils/NSString+Utils.h>

#import "HistoryViewController.h"
#import "NotificationViewController.h"
#import "InAppSubscriptionViewController.h"
#import "OnboardingExternalCallViewController.h"
#import "ShowExternalCallViewController.h"
#import "InvitationExternalCallViewController.h"
#import "TemplateExternalCallViewController.h"
#import "MenuAddExternalCallView.h"
#import "CreateExternalCallViewController.h"
#import "TransferCallViewController.h"

#import "CallCell.h"
#import "AddExternalCallCell.h"
#import "SectionCallView.h"
#import "CellActionView.h"
#import "CallAgainConfirmView.h"
#import "DeleteConfirmView.h"

#import "DeviceAuthorization.h"
#import "SpaceSetting.h"
#import "UICall.h"
#import "UICallReceiver.h"
#import "UIPremiumFeature.h"
#import "PremiumFeatureConfirmView.h"
#import "OnboardingDetailView.h"
#import "UIViewController+ProgressIndicator.h"
#import "UIView+Toast.h"

#import <TwinmeCommon/AlertMessageView.h>
#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/CallsService.h>
#import <TwinmeCommon/CallViewController.h>
#import <TwinmeCommon/ContactCell.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/UIContact.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_NO_CALL_MARGIN_TOP = 160.0;

static NSString *SECTION_CALL_VIEW_IDENTIFIER = @"SectionCallViewIdentifier";
static NSString *ADD_EXTERNAL_CALL_CELL_IDENTIFIER = @"AddExternalCallCellIdentifier";
static NSString *CALL_CELL_IDENTIFIER = @"CallCellIdentifier";
static NSString *CONTACT_CELL_IDENTIFIER = @"ContactCellIdentifier";

static const int CREATE_LINK_CALL_SECTION = 0;
static const int TRANSFER_CALL_SECTION = 1;
static const int EXTERNAL_CALL_SECTION = 2;
static const int LAST_CALLS_SECTION = 3;
static const int CALLS_VIEW_SECTION_COUNT = 4;

static const int NB_CALL_RECEIVER = 3;

//
// Interface: HistoryViewController
//

@interface HistoryViewController () <UITableViewDataSource, UITableViewDelegate, CallsServiceDelegate, SectionCallDelegate, BottomSheetViewDelegate, AlertMessageViewDelegate, OnboardingExternalCallDelegate, MenuAddExternalCallViewDelegate>

@property (weak, nonatomic) IBOutlet UITableView *callsTableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallImageViewWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallImageViewTopConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *noCallImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallTitleLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallTitleLabelTopConstraint;
@property (weak, nonatomic) IBOutlet UILabel *noCallTitleLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *noCallLabelTopConstraint;
@property (weak, nonatomic) IBOutlet UILabel *noCallLabel;
@property (nonatomic) UISegmentedControl *segmentedControl;
@property (nonatomic) UIBarButtonItem *resetCallsBarButtonItem;

@property (nonatomic) NSMutableDictionary<NSUUID*, UIContact*> *uiContacts;
@property (nonatomic) NSMutableArray<TLCallDescriptor *> *allCalls;
@property (nonatomic) NSArray<TLCallDescriptor *> *filteredCalls;
@property (nonatomic) NSMutableArray<UICall *> *uiCalls;
@property (nonatomic) NSMutableArray<UICallReceiver *> *uiCallReceivers;
@property (nonatomic) CallsService *callsService;
@property (nonatomic) id<TLOriginator> callOriginator;
@property (nonatomic) TLCallDescriptor *callDescriptor;
@property (nonatomic) TLCallReceiver *callReceiverToDelete;
@property (nonatomic) UICallReceiver *callReceiverTransfer;

@property (nonatomic) BOOL onlyMissedCalls;
@property (nonatomic) BOOL resetAllCalls;
@property (nonatomic) BOOL displayAllCallReceiver;
@property (nonatomic) int nbCallReceivers;
@property (nonatomic) BOOL refreshTableScheduled;

- (void)deleteOriginator:(nonnull id<TLOriginator>)originator;

@end

//
// Implementation: HistoryViewController
//

#undef LOG_TAG
#define LOG_TAG @"HistoryViewController"

@implementation HistoryViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _onlyMissedCalls = NO;
        _resetAllCalls = NO;
        _displayAllCallReceiver = NO;
        _nbCallReceivers = NO;
        _uiCalls = [[NSMutableArray alloc] init];
        _uiCallReceivers = [[NSMutableArray alloc] init];
        _allCalls = [[NSMutableArray alloc] init];
        _filteredCalls = [[NSArray alloc] init];
        _uiContacts = [[NSMutableDictionary alloc]init];
        _callsService = [[CallsService alloc] initWithTwinmeContext:self.twinmeContext delegate:self originator:nil];
    }
    
    return self;
}

- (void)encodeWithCoder:(nonnull NSCoder *)coder { 
    DDLogVerbose(@"%@ encodeWithCoder: %@", LOG_TAG, coder);
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %d", LOG_TAG, animated);
    
    [super viewWillAppear:animated];
    
    [self.navigationController.navigationBar setPrefersLargeTitles:YES];
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAutomatic;
    
    [self reloadData];
    [self updateCurrentSpace];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %d", LOG_TAG, animated);
    
    [super viewWillDisappear:animated];
    
    if (self.navigationController.topViewController != self) {
        [self.navigationController.navigationBar setPrefersLargeTitles:NO];
    }
}

- (BOOL)hidesBottomBarWhenPushed {
    DDLogVerbose(@"%@ hidesBottomBarWhenPushed", LOG_TAG);
    
    return NO;
}

#pragma mark - CallsServiceDelegate

- (void)onSetCurrentSpace:(nonnull TLSpace *)space {
    DDLogVerbose(@"%@ onSetCurrentSpace: %@", LOG_TAG, space);
        
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.callsTableView scrollsToTop];
    });
    
    [self.uiContacts removeAllObjects];
    [self.allCalls removeAllObjects];
    [self.uiCallReceivers removeAllObjects];
    self.filteredCalls = [[NSArray alloc]init];
    [self reloadData];
    [self setLeftBarButtonItem:self.callsService profile:space.profile];
    
    TLSpaceSettings *spaceSettings = space.settings;
    if ([space.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
        spaceSettings = self.twinmeContext.defaultSpaceSettings;
    }
    
    if (![Design.MAIN_STYLE isEqualToString:spaceSettings.style]) {
        [Design setMainColor:spaceSettings.style];
    }
    
    TwinmeNavigationController *navigationController = (TwinmeNavigationController *)self.navigationController;
    [navigationController setNavigationBarStyle];
}

- (void)onGetSpace:(nonnull TLSpace *)space avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ onGetSpace: %@", LOG_TAG, space);
    
    [self setLeftBarButtonItem:self.callsService profile:space.profile];
}

- (void)onUpdateSpace:(nonnull TLSpace *)space {
    DDLogVerbose(@"%@ onUpdateSpace: %@", LOG_TAG, space);
    
    [self setLeftBarButtonItem:self.callsService profile:space.profile];
    
    TwinmeNavigationController *navigationController = (TwinmeNavigationController *) self.navigationController;
    [navigationController setNavigationBarStyle];
}

- (void)onGetDescriptors:(nonnull NSArray<TLCallDescriptor *> *)descriptors {
    DDLogVerbose(@"%@ onGetDescriptors: %@", LOG_TAG, descriptors);
    
    for (TLCallDescriptor *descriptor in descriptors) {
        if (![self.allCalls containsObject:descriptor]) {
            [self.allCalls addObject:descriptor];
        }
    }
    
    if (self.resetAllCalls) {
        NSInteger count = self.allCalls.count;
        if (count == 0) {
            self.resetAllCalls = NO;
            self.resetCallsBarButtonItem.enabled = NO;
            [self hideProgressIndicator];
            [self updateCalls];
        } else {
            for (NSInteger i = 0; i < count; i++) {
                TLCallDescriptor *callDescriptor = self.allCalls[i];
                [self.callsService deleteCallDescriptor:callDescriptor];
            }
        }
    } else {
        [self updateCalls];
    }
}

- (void)onAddDescriptor:(nonnull TLCallDescriptor *)descriptor {
    DDLogVerbose(@"%@ onAddDescriptor: %@", LOG_TAG, descriptor);
    
    if (![descriptor isTerminated]) {
        return;
    }
    
    if (![self.allCalls containsObject:descriptor]) {
        [self.allCalls insertObject:descriptor atIndex:0];
    }
    
    [self updateCalls];
}

- (void)onUpdateDescriptor:(nonnull TLCallDescriptor *)descriptor {
    DDLogVerbose(@"%@ onAddDescriptor: %@", LOG_TAG, descriptor);
    
    if (![descriptor isTerminated]) {
        return;
    }
    
    BOOL isUpdated = NO;
    NSInteger count = self.allCalls.count;
    for (int i = 0; i < count; i++) {
        TLCallDescriptor *lDescriptor = [self.allCalls objectAtIndex:i];
        if ([lDescriptor isEqualDescriptor:descriptor]) {
            [self.allCalls replaceObjectAtIndex:i withObject:descriptor];
            isUpdated = YES;
            break;
        }
    }
    
    if (!isUpdated) {
        [self.allCalls insertObject:descriptor atIndex:0];
    }
    
    [self updateCalls];
}

- (void)onDeleteDescriptors:(nonnull NSSet<TLDescriptorId *> *)descriptors {
    DDLogVerbose(@"%@ onDeleteDescriptors: %@", LOG_TAG, descriptors);
    
    NSMutableSet *descriptorList = [[NSMutableSet alloc] initWithSet:descriptors];
    for (TLCallDescriptor *lDescriptor in self.allCalls) {
        TLDescriptorId *descriptorId = lDescriptor.descriptorId;
        if ([descriptorList containsObject:descriptorId]) {
            [descriptorList removeObject:descriptorId];
            [self.allCalls removeObject:lDescriptor];
            if (descriptorList.count == 0) {
                break;
            }
        }
    }
    
    if (self.resetAllCalls && self.allCalls.count == 0) {
        if ([self.callsService isGetDescriptorsDone]) {
            self.resetAllCalls = NO;
            self.resetCallsBarButtonItem.enabled = NO;
            [self hideProgressIndicator];
            [self updateCalls];
        } else {
            [self getPreviousDescriptors];
        }
    } else if (!self.resetAllCalls) {
        [self updateCalls];
    }
}

- (void)onCreateOriginator:(nonnull id<TLOriginator>)originator avatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ onCreateContact: %@", LOG_TAG, originator);
    
    UIContact *uiContact = [[UIContact alloc] initWithContact:originator avatar:avatar];
    [self.uiContacts setObject:uiContact forKey:originator.uuid];
    [self.uiContacts setObject:uiContact forKey:originator.twincodeOutboundId];
}

- (void)onUpdateOriginator:(nonnull TLContact *)contact avatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ onUpdateContact: %@", LOG_TAG, contact);
    
    UIContact *uiContact = self.uiContacts[contact.uuid];
    if (uiContact) {
        if (contact.hasPeer) {
            [uiContact setContact:contact avatar:avatar];
        } else {
            [self deleteOriginator:contact];
        }
        [self updateCalls];
    }
}

- (void)onDeleteOriginator:(id<TLOriginator>)originator {
    DDLogVerbose(@"%@ onDeleteContact: %@", LOG_TAG, originator);
    
    UIContact *uiContact = self.uiContacts[originator.uuid];
    if (uiContact) {
        [self deleteOriginator:originator];
    }
}

- (void)onResetConversation:(id<TLConversation>)conversation clearMode:(TLConversationServiceClearMode)clearMode {
    DDLogVerbose(@"%@ onResetConversation: %@ clearMode: %d", LOG_TAG, conversation, clearMode);
    
    if (clearMode == TLConversationServiceClearMedia) {
        return;
    }
    for (int i = 0; i < [self.allCalls count]; i++) {
        TLCallDescriptor *descriptor = [self.allCalls objectAtIndex:i];
        if ([descriptor isTwincodeOutbound:conversation.twincodeOutboundId] || [descriptor isTwincodeOutbound:conversation.peerTwincodeOutboundId]) {
            [self.allCalls removeObject:descriptor];
            i--;
        }
    }
    
    [self updateCalls];
}

- (void)onGetOriginators:(nonnull NSArray<id<TLOriginator>> *)originators {
    DDLogVerbose(@"%@ onGetOriginators: %@", LOG_TAG, originators);
    
    for (id<TLOriginator> originator in originators) {
        UIContact *uiContact = [[UIContact alloc] initWithContact:originator];
        [self.uiContacts setObject:uiContact forKey:originator.uuid];
        [self.uiContacts setObject:uiContact forKey:originator.twincodeOutboundId];
        
        if (originator.isGroup) {
            [self.callsService getImageWithGroup:originator withBlock:^(UIImage *image) {
                [uiContact updateAvatar:image];
                [self refreshTable];
            }];
        } else {
            [self.callsService getImageWithContact:originator withBlock:^(UIImage *image) {
                [uiContact updateAvatar:image];
                [self refreshTable];
            }];
        }
    }
}

- (void)onGetCallReceivers:(NSArray<TLCallReceiver *> *)callReceivers {
    DDLogVerbose(@"%@ onGetCallReceivers: %@", LOG_TAG, callReceivers);
    
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSCalendarUnit calendarUnit = NSCalendarUnitYear | NSCalendarUnitMonth |  NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute;
    NSDateComponents *dateComponents = [calendar components:calendarUnit fromDate:[NSDate date]];
    TLDate *date = [[TLDate alloc]initWithYear:(int)dateComponents.year month:(int)dateComponents.month day:(int)dateComponents.day];
    TLTime *time = [[TLTime alloc] initWithHour:(int)dateComponents.hour minute:(int)dateComponents.minute];
    TLDateTime *dateTime = [[TLDateTime alloc] initWithDate:date time:time];
    
    for (TLCallReceiver *callReceiver in callReceivers) {
        
        if (callReceiver.isTransfer) {
            [self updateUICallReceiver:callReceiver avatar:nil];
        } else {
            TLDateTime *expireDateTime = [self getExpireDateTime:callReceiver];
            
            if (expireDateTime && [expireDateTime compare:dateTime] == NSOrderedAscending) {
                [self.callsService deleteCallReceiverWithCallReceiver:callReceiver];
            } else {
                UIContact *uiContact = [[UIContact alloc] initWithContact:callReceiver];
                [self.uiContacts setObject:uiContact forKey:callReceiver.uuid];
                [self.uiContacts setObject:uiContact forKey:callReceiver.twincodeOutboundId];
                [self updateUICallReceiver:callReceiver avatar:nil];
            }
        }
    }

    [self updateCalls];
}

- (void)onCreateCallReceiver:(nonnull TLCallReceiver *)callReceiver {
    DDLogVerbose(@"%@ onCreateCallReceiver: %@", LOG_TAG, callReceiver);
    
    UIContact *uiContact = [[UIContact alloc] initWithContact:callReceiver];
    [self.uiContacts setObject:uiContact forKey:callReceiver.uuid];
    [self.uiContacts setObject:uiContact forKey:callReceiver.twincodeOutboundId];
    [self updateUICallReceiver:callReceiver avatar:nil];
        
    [self updateCalls];
}

- (void)onUpdateCallReceiver:(nonnull TLCallReceiver *)callReceiver {
    DDLogVerbose(@"%@ onUpdateCallReceiver: %@", LOG_TAG, callReceiver);
    
    if (callReceiver.isTransfer) {
        [self updateUICallReceiver:callReceiver avatar:nil];
    } else {
        for (UICallReceiver *uiCallReceiver in self.uiCallReceivers) {
            if ([uiCallReceiver.callReceiver.uuid isEqual:callReceiver.uuid]) {
                UIContact *uiContact = [[UIContact alloc] initWithContact:callReceiver];
                [self.uiContacts setObject:uiContact forKey:callReceiver.uuid];
                [self.uiContacts setObject:uiContact forKey:callReceiver.twincodeOutboundId];
                
                [self updateUICallReceiver:callReceiver avatar:nil];
                break;
            }
        }
    }
    
    [self updateCalls];
}

- (void)onDeleteCallReceiver:(nonnull NSUUID *)callReceiverId {
    DDLogVerbose(@"%@ onDeleteCallReceiver: %@", LOG_TAG, callReceiverId);
        
    if ([callReceiverId isEqual:self.callReceiverToDelete.uuid]) {
        self.callReceiverToDelete = nil;
    }
    
    if ([callReceiverId isEqual:self.callReceiverTransfer.callReceiver.uuid]) {
        self.callReceiverTransfer = nil;
    }
    
    for (UICallReceiver *uiCallReceiver in self.uiCallReceivers) {
        if ([callReceiverId isEqual:uiCallReceiver.callReceiver.uuid]) {
            [self.uiContacts removeObjectForKey:uiCallReceiver.callReceiver.uuid];
            [self.uiContacts removeObjectForKey:uiCallReceiver.callReceiver.twincodeOutboundId];
            [self.uiCallReceivers removeObject:uiCallReceiver];
            break;
        }
    }
    
    [self updateCalls];
}

- (void)onGetGroupMembers:(nonnull NSMutableArray<id<TLGroupMemberConversation>> *)members {
    DDLogVerbose(@"%@ onGetGroupMembers: %@", LOG_TAG, members);
    
    if (members.count + 1 > MAX_CALL_GROUP_PARTICIPANTS) {
        AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
        alertMessageView.alertMessageViewDelegate = self;
        [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:[NSString stringWithFormat:TwinmeLocalizedString(@"call_view_max_participant_message", nil), MAX_CALL_GROUP_PARTICIPANTS]];
        [self.tabBarController.view addSubview:alertMessageView];
        [alertMessageView showAlertView];
        
        return;
    }
    
    [self callAgain];
}

- (void)onGetCountCallReceivers:(int)countCallReceivers {
    DDLogVerbose(@"%@ onGetCountCallReceivers: %d", LOG_TAG, countCallReceivers);
    
    if ([self.twinmeApplication startOnboarding:OnboardingTypeExternalCall]) {
        OnboardingExternalCallViewController *onboardingExternalCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"OnboardingExternalCallViewController"];
        onboardingExternalCallViewController.onboardingExternalCallDelegate = self;
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        onboardingExternalCallViewController.createExternalCallEnable = [self.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall] || countCallReceivers < 2;
        [onboardingExternalCallViewController showInView:mainViewController];
    } else if (countCallReceivers >= 2 && ![self.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall]) {
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        PremiumFeatureConfirmView *premiumFeatureConfirmView = [[PremiumFeatureConfirmView alloc] init];
        premiumFeatureConfirmView.bottomSheetViewDelegate = self;
        [premiumFeatureConfirmView initWithPremiumFeature:[[UIPremiumFeature alloc]initWithFeatureType:FeatureTypeClickToCall spaceSettings:self.currentSpaceSettings] parentViewController:mainViewController];
        [mainViewController.view addSubview:premiumFeatureConfirmView];
        [premiumFeatureConfirmView showConfirmView];
    } else {
        TemplateExternalCallViewController *templateExternalCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"TemplateExternalCallViewController"];
        [self.navigationController pushViewController:templateExternalCallViewController animated:YES];
    }
}

- (void)showProgressIndicator {
    DDLogVerbose(@"%@ showProgressIndicator", LOG_TAG);
    [super showProgressIndicator];
}

- (void)hideProgressIndicator {
    DDLogVerbose(@"%@ hideProgressIndicator", LOG_TAG);
    [super hideProgressIndicator];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    if (!self.currentSpace.profile) {
        return 0;
    }
    
    return CALLS_VIEW_SECTION_COUNT;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CREATE_LINK_CALL_SECTION) {
        return 1;
    } else if (section == TRANSFER_CALL_SECTION) {
        return self.callReceiverTransfer ? 1 : 0;
    } else if (section == EXTERNAL_CALL_SECTION) {
        return self.nbCallReceivers;
    }
    
    return self.uiCalls.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    
    if (indexPath.section == CREATE_LINK_CALL_SECTION) {
        return UITableViewAutomaticDimension;
    }

    return Design.CELL_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
            
    if (section == CREATE_LINK_CALL_SECTION) {
        return CGFLOAT_MIN;
    } else if (section == TRANSFER_CALL_SECTION && self.callReceiverTransfer != nil) {
        return Design.SECTION_TAB_HEIGHT;
    } else if (section == EXTERNAL_CALL_SECTION && self.nbCallReceivers > 0) {
        return self.callReceiverTransfer != nil ? Design.SETTING_SECTION_HEIGHT : Design.SECTION_TAB_HEIGHT;
    } else if (section == LAST_CALLS_SECTION && self.filteredCalls.count > 0) {
        return Design.SETTING_SECTION_HEIGHT;
    }
    
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CREATE_LINK_CALL_SECTION || (section == TRANSFER_CALL_SECTION && !self.callReceiverTransfer) || (section == EXTERNAL_CALL_SECTION && self.nbCallReceivers == 0) || (section == LAST_CALLS_SECTION && self.filteredCalls.count == 0)) {
        return [[UIView alloc]init];
    }
    
    SectionCallView *sectionCallView = [tableView dequeueReusableHeaderFooterViewWithIdentifier:SECTION_CALL_VIEW_IDENTIFIER];
    if (!sectionCallView) {
        sectionCallView = [[SectionCallView alloc] initWithReuseIdentifier:SECTION_CALL_VIEW_IDENTIFIER];
    }
    
    sectionCallView.sectionCallDelegate = self;
        
    NSString *sectionName = @"";
    BOOL showRightAction = NO;
    switch (section) {
        case EXTERNAL_CALL_SECTION:
            sectionName = TwinmeLocalizedString(@"premium_services_view_click_to_call_title", nil);
            if (self.displayAllCallReceiver || self.uiCallReceivers.count <= NB_CALL_RECEIVER) {
                showRightAction = NO;
            } else {
                showRightAction = YES;
            }
            
            break;
                
        case LAST_CALLS_SECTION:
            sectionName = TwinmeLocalizedString(@"show_contact_view_history_title", nil);
            break;
            
        case TRANSFER_CALL_SECTION:
            sectionName = TwinmeLocalizedString(@"premium_services_view_transfert_title", nil);
            break;
            
        default:
            sectionName = @"";
            break;
    }
    
    [sectionCallView bindWithTitle:sectionName hideSeparator:YES uppercaseString:YES showRightAction:showRightAction];
    
    return sectionCallView;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == CREATE_LINK_CALL_SECTION) {
        AddExternalCallCell *addExternalCallCell = (AddExternalCallCell *)[tableView dequeueReusableCellWithIdentifier:ADD_EXTERNAL_CALL_CELL_IDENTIFIER];
        if (!addExternalCallCell) {
            addExternalCallCell = [[AddExternalCallCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:ADD_EXTERNAL_CALL_CELL_IDENTIFIER];
        }
        
        [addExternalCallCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [addExternalCallCell bindWithTitle:TwinmeLocalizedString(@"calls_view_create_call_link_title", nil) subTitle:TwinmeLocalizedString(@"calls_view_create_call_link_subtitle", nil)];
        [addExternalCallCell applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
        [addExternalCallCell configureContainerWithBackgroundColor:Design.ADD_CONTAINER_BACKGROUND_COLOR];
        [addExternalCallCell configureContainerWithGradient];
        
        return addExternalCallCell;
    } else if (indexPath.section == EXTERNAL_CALL_SECTION || indexPath.section == TRANSFER_CALL_SECTION) {
        ContactCell *contactCell = (ContactCell *)[tableView dequeueReusableCellWithIdentifier:CONTACT_CELL_IDENTIFIER];
        if (!contactCell) {
            contactCell = [[ContactCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:CONTACT_CELL_IDENTIFIER];
        }
        
        if (indexPath.section == EXTERNAL_CALL_SECTION) {
            if (indexPath.row < self.uiCallReceivers.count) {
                UICallReceiver *uiCallReceiver = self.uiCallReceivers[indexPath.row];
                BOOL hideSchedule = YES;
                
                if (uiCallReceiver.callReceiver.capabilities && uiCallReceiver.callReceiver.capabilities.schedule) {
                    hideSchedule = !uiCallReceiver.callReceiver.capabilities.schedule.enabled;
                }
                BOOL hideSeparator = indexPath.row + 1 == self.nbCallReceivers ? YES : NO;

                [contactCell bindWithName:uiCallReceiver.name avatar:uiCallReceiver.avatar hideSeparator:hideSeparator hideSchedule:hideSchedule conferenceCall:[uiCallReceiver.callReceiver isConference]];
            }
        } else {
            [contactCell bindWithName:self.callReceiverTransfer.name avatar:self.callReceiverTransfer.avatar hideSeparator:YES hideSchedule:YES conferenceCall:NO];
        }
        
        [contactCell configureContainerWithBackgroundColor:Design.WHITE_COLOR];
        [contactCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
        
        return contactCell;
    } else {
        if (indexPath.row == [self.uiCalls count] - 1 && ![self.callsService isGetDescriptorsDone]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self getPreviousDescriptors];
            });
        }
        
        CallCell *callCell = (CallCell *)[tableView dequeueReusableCellWithIdentifier:CALL_CELL_IDENTIFIER];
        if (!callCell) {
            callCell = [[CallCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:CALL_CELL_IDENTIFIER];
        }
        
        if (indexPath.row < self.uiCalls.count) {
            UICall *uiCall = [self.uiCalls objectAtIndex:indexPath.row];
            
            BOOL hideSeparator = indexPath.row + 1 == self.uiCalls.count ? YES : NO;
            [callCell bindWithCall:uiCall hideSeparator:hideSeparator];
        }

        [callCell configureContainerWithBackgroundColor:Design.WHITE_COLOR];
        [callCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
    
        return callCell;
    }
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    
    if (indexPath.section == CREATE_LINK_CALL_SECTION || indexPath.section == TRANSFER_CALL_SECTION) {
        return nil;
    }
    
    // Get the UI call now since the list could change while contextualActionWithStyle executes.
    UICall *uiCall = nil;
    UICallReceiver *uiCallReceiver = nil;

    if (indexPath.section == LAST_CALLS_SECTION && indexPath.row < self.uiCalls.count) {
        uiCall = [self.uiCalls objectAtIndex:indexPath.row];
    } else if (indexPath.section == EXTERNAL_CALL_SECTION && indexPath.row < self.uiCallReceivers.count) {
        uiCallReceiver = [self.uiCallReceivers objectAtIndex:indexPath.row];
    }
    
    if (!uiCall && !uiCallReceiver) {
        return nil;
    }
    
    UIContextualAction *deleteAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:TwinmeLocalizedString(@"application_remove", nil) handler:^(UIContextualAction * _Nonnull action, __kindof UIView * _Nonnull sourceView, void (^ _Nonnull completionHandler)(BOOL)) {
        
        if (uiCall) {
            [self handleDeleteHistory:uiCall];
        } else if (uiCallReceiver) {
            [self handleDeleteCallReceiver:uiCallReceiver];
        }
    }];
    
    if (@available(iOS 26.0, *)) {
        deleteAction.image = [UIImage imageNamed:@"ToolbarTrash"];
    } else {
        CellActionView *deleteActionView = [[CellActionView alloc]initWithTitle:TwinmeLocalizedString(@"application_remove", nil) icon:@"ToolbarTrash" backgroundColor:[UIColor clearColor] iconWidth:32 iconHeight:38 iconTopMargin:28];
        deleteAction.image = [deleteActionView imageFromView];
    }
    
    deleteAction.backgroundColor = Design.DELETE_COLOR_RED;
    
    UIContextualAction *shareAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:TwinmeLocalizedString(@"share_view_title", nil) handler:^(UIContextualAction * _Nonnull action, __kindof UIView * _Nonnull sourceView, void (^ _Nonnull completionHandler)(BOOL)) {
            [self handleShareCallReceiver:uiCallReceiver];
        }];
    
    if (@available(iOS 26.0, *)) {
        shareAction.image = [UIImage imageNamed:@"QRCode"];
    } else {
        CellActionView *shareActionView = [[CellActionView alloc]initWithTitle:TwinmeLocalizedString(@"share_view_title", nil) icon:@"QRCode" backgroundColor:[UIColor clearColor] iconWidth:38 iconHeight:38 iconTopMargin:28];
        shareAction.image = [shareActionView imageFromView];
    }
    
    shareAction.backgroundColor = Design.MAIN_COLOR;
    
    if (indexPath.section == LAST_CALLS_SECTION) {
        UISwipeActionsConfiguration *swipeActionConfiguration = [UISwipeActionsConfiguration configurationWithActions:@[deleteAction]];
        swipeActionConfiguration.performsFirstActionWithFullSwipe = NO;
        return swipeActionConfiguration;
    } else {
        UISwipeActionsConfiguration *swipeActionConfiguration = [UISwipeActionsConfiguration configurationWithActions:@[shareAction, deleteAction]];
        swipeActionConfiguration.performsFirstActionWithFullSwipe = NO;
        return swipeActionConfiguration;
    }
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == LAST_CALLS_SECTION) {
        if (!self.twinmeApplication.inCall) {
            UICall *uiCall = [self.uiCalls objectAtIndex:indexPath.row];
            self.callDescriptor = [uiCall getLastCallDescriptor];
            
            BOOL isCallReceiver = [uiCall.uiContact.contact isKindOfClass:[TLCallReceiver class]];
            if (isCallReceiver) {
                TLCallReceiver *callReceiver = (TLCallReceiver *)uiCall.uiContact.contact;
                if (![callReceiver isConference]) {
                    return;
                }
            }
            
            self.callOriginator = uiCall.uiContact.contact;
            
            if ([self hasSchedule]) {
                [self showSchedule];
                return;
            }
            
            if (!isCallReceiver && self.callOriginator.isGroup) {
                [self.callsService getGroupMembers:self.callOriginator];
            } else {
                [self callAgain];
            }
        }
    } else if (indexPath.section == EXTERNAL_CALL_SECTION) {
        UICallReceiver *uiCallReceiver = [self.uiCallReceivers objectAtIndex:indexPath.row];
        ShowExternalCallViewController *showExternalCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"ShowExternalCallViewController"];
        [showExternalCallViewController initWithCallReceiver:uiCallReceiver.callReceiver];
        [self.navigationController pushViewController:showExternalCallViewController animated:YES];
    } else if (indexPath.section == CREATE_LINK_CALL_SECTION) {
        MenuAddExternalCallView *menu = [[MenuAddExternalCallView alloc] init];
        menu.menuAddExternalCallViewDelegate = self;
        [self.tabBarController.view addSubview:menu];
        [menu openMenu];
    } else if (indexPath.section == TRANSFER_CALL_SECTION) {
        TransferCallViewController *transferCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"TransferCallViewController"];
        [transferCallViewController initWithCallReceiver:self.callReceiverTransfer.callReceiver];
        [self.navigationController pushViewController:transferCallViewController animated:YES];
    }
}

#pragma mark - MenuAddExternalCallViewDelegate

- (void)menuAddExternalCallDidSelectClickToCall:(MenuAddExternalCallView *)menuAddExternalCallView {
    DDLogVerbose(@"%@ menuAddExternalCallDidSelectClickToCall: %@", LOG_TAG, menuAddExternalCallView);

    [menuAddExternalCallView removeFromSuperview];
    [self.callsService countCallReceivers];
}

- (void)menuAddExternalCallDidSelectTransfer:(MenuAddExternalCallView *)menuAddExternalCallView {
    DDLogVerbose(@"%@ menuAddExternalCallDidSelectTransfer: %@", LOG_TAG, menuAddExternalCallView);

    [menuAddExternalCallView removeFromSuperview];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    TwinmeNavigationController *twinmeNavigationController = [mainViewController selectedViewController];
    
    if (![delegate.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall]) {
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        TwinmeNavigationController *twinmeNavigationController = [mainViewController selectedViewController];
        
        if ([self.twinmeApplication startOnboarding:OnboardingTypeTransferCall] && !self.callReceiverTransfer) {
            OnboardingDetailView *onboardingDetailView = [[OnboardingDetailView alloc] init];
            onboardingDetailView.bottomSheetViewDelegate = self;
            [onboardingDetailView initWithPremiumFeature:[[UIPremiumFeature alloc]initWithFeatureType:FeatureTypeTransfertCall spaceSettings:self.currentSpaceSettings]];
            [twinmeNavigationController.tabBarController.view addSubview:onboardingDetailView];
            [onboardingDetailView showConfirmView];
        } else {
            [self showExternalCallFeature:FeatureTypeTransfertCall];
        }
    } else if (!self.callReceiverTransfer) {
        CreateExternalCallViewController *createExternalCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"CreateExternalCallViewController"];
        createExternalCallViewController.isTransfert = YES;
        [twinmeNavigationController pushViewController:createExternalCallViewController animated:YES];
    } else {
        TransferCallViewController *transferCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"TransferCallViewController"];
        [transferCallViewController initWithCallReceiver:self.callReceiverTransfer.callReceiver];
        [twinmeNavigationController pushViewController:transferCallViewController animated:YES];
    }
}

- (void)cancelMenuAddExternalCallView:(MenuAddExternalCallView *)menuAddExternalCallView {
    DDLogVerbose(@"%@ cancelMenuAddExternalCallView: %@", LOG_TAG, menuAddExternalCallView);

    [menuAddExternalCallView removeFromSuperview];
}

- (void)showExternalCallFeature:(FeatureType)featureType {
    DDLogVerbose(@"%@ showExternalCallFeature: %ld", LOG_TAG, (long)featureType);

    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    PremiumFeatureConfirmView *confirmView = [[PremiumFeatureConfirmView alloc] init];
    confirmView.bottomSheetViewDelegate = self;
    [confirmView initWithPremiumFeature:[[UIPremiumFeature alloc] initWithFeatureType:featureType
        spaceSettings:[self currentSpaceSettings]] parentViewController:mainViewController];
    [mainViewController.view addSubview:confirmView];
    [confirmView showConfirmView];
}

#pragma mark - SectionCallDelegate

 - (void)didTapRight {
    DDLogVerbose(@"%@ didTapRight", LOG_TAG);
    
    self.displayAllCallReceiver = YES;
    
    [self reloadData];
}

#pragma mark - BottomSheetViewDelegate

- (void)didTapConfirm:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapConfirm: %@", LOG_TAG, abstractBottomSheetView);
    
    if ([abstractBottomSheetView isKindOfClass:[PremiumFeatureConfirmView class]]) {
        InAppSubscriptionViewController *inAppSubscriptionViewController = [[UIStoryboard storyboardWithName:@"iPhone" bundle:nil] instantiateViewControllerWithIdentifier:@"InAppSubscriptionViewController"];
        TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc]initWithRootViewController:inAppSubscriptionViewController];
        [self.navigationController presentViewController:navigationController animated:YES completion:nil];
    } else if ([abstractBottomSheetView isKindOfClass:[DeleteConfirmView class]]) {
        DeleteConfirmView *deleteConfirmView = (DeleteConfirmView *)abstractBottomSheetView;
        if (deleteConfirmView.deleteConfirmType == DeleteConfirmTypeHistory) {
            self.resetAllCalls = YES;
            self.resetCallsBarButtonItem.enabled = NO;
            [self showProgressIndicator];
            
            NSInteger count = self.allCalls.count;
            for (NSInteger i = 0; i < count; i++) {
                TLCallDescriptor *callDescriptor = self.allCalls[i];
                [self.callsService deleteCallDescriptor:callDescriptor];
            }
        } else if (deleteConfirmView.deleteConfirmType == DeleteConfirmTypeOriginator && self.callReceiverToDelete) {
            [self.callsService deleteCallReceiverWithCallReceiver:self.callReceiverToDelete];
        }
    } else if ([abstractBottomSheetView isKindOfClass:[CallAgainConfirmView class]]) {
        if (self.callOriginator) {
            if (self.callDescriptor.isVideo) {
                [self startVideoCallWithPermissionCheck];
            } else {
                [self startAudioCallWithPermissionCheck];
            }
        }
        
        self.callDescriptor = nil;
    } else if ([abstractBottomSheetView isKindOfClass:[OnboardingDetailView class]]) {
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        if (![delegate.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall]) {
            [self showExternalCallFeature:FeatureTypeTransfertCall];
        }
    }
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didTapCancel:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapCancel: %@", LOG_TAG, abstractBottomSheetView);
    
    if ([abstractBottomSheetView isKindOfClass:[OnboardingDetailView class]]) {
        [self.twinmeApplication setShowOnboardingType:OnboardingTypeTransferCall state:NO];
    }
    
    self.callReceiverToDelete = nil;
    self.callDescriptor = nil;
    [abstractBottomSheetView closeConfirmView];
}

- (void)didClose:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didClose: %@", LOG_TAG, abstractBottomSheetView);
    
    self.callReceiverToDelete = nil;
    self.callDescriptor = nil;
    [abstractBottomSheetView closeConfirmView];
}

- (void)didFinishCloseAnimation:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didFinishCloseAnimation: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView removeFromSuperview];
}

#pragma mark - AlertMessageViewDelegate

- (void)didCloseAlertMessage:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didCloseAlertMessage: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView closeAlertView];
}

- (void)didFinishCloseAlertMessageAnimation:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didFinishCloseAlertMessageAnimation: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView removeFromSuperview];
}

#pragma mark - OnboardingExternalCallDelegate

- (void)didTouchCreateExernalCall {
    DDLogVerbose(@"%@ didTouchCreateExernalCall", LOG_TAG);
    
    PremiumFeatureConfirmView *premiumFeatureConfirmView = [[PremiumFeatureConfirmView alloc] init];
    premiumFeatureConfirmView.bottomSheetViewDelegate = self;
    [premiumFeatureConfirmView initWithPremiumFeature:[[UIPremiumFeature alloc]initWithFeatureType:FeatureTypeClickToCall spaceSettings:[self currentSpaceSettings]] parentViewController:self.tabBarController];
    [self.tabBarController.view addSubview:premiumFeatureConfirmView];
    [premiumFeatureConfirmView showConfirmView];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.view.backgroundColor = Design.WHITE_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"calls_view_title", nil).capitalizedString];
    
    self.resetCallsBarButtonItem = [[UIBarButtonItem alloc]initWithImage:[UIImage imageNamed:@"ActionBarDelete"] style:UIBarButtonItemStylePlain target:self action:@selector(handleResetTapGesture:)];
    self.resetCallsBarButtonItem.accessibilityLabel = TwinmeLocalizedString(@"calls_view_reset_title", nil);
    self.resetCallsBarButtonItem.enabled = NO;
    self.navigationItem.rightBarButtonItem = self.resetCallsBarButtonItem;
    
    self.segmentedControl = [[UISegmentedControl alloc]initWithItems:@[TwinmeLocalizedString(@"calls_view_all_call_segmented_control", nil), TwinmeLocalizedString(@"calls_view_missed_call_segmented_control", nil)]];
    self.segmentedControl.selectedSegmentIndex = 0;
    [self.segmentedControl addTarget:self action:@selector(segmentedControlValueDidChange:) forControlEvents:UIControlEventValueChanged];
    
    if (@available(iOS 26.0, *)) {
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.BLACK_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateNormal];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.MAIN_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateSelected];
    } else {
        self.segmentedControl.tintColor = [UIColor whiteColor];
        self.segmentedControl.selectedSegmentTintColor = [UIColor whiteColor];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, [UIColor whiteColor], NSForegroundColorAttributeName, nil] forState:UIControlStateNormal];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.MAIN_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateSelected];
    }
    
    self.navigationItem.titleView = self.segmentedControl;
    
    self.callsTableView.delegate = self;
    self.callsTableView.dataSource = self;
    self.callsTableView.backgroundColor = [UIColor clearColor];
    self.callsTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.callsTableView registerNib:[UINib nibWithNibName:@"SectionCallView" bundle:nil] forHeaderFooterViewReuseIdentifier:SECTION_CALL_VIEW_IDENTIFIER];
    [self.callsTableView registerNib:[UINib nibWithNibName:@"AddExternalCallCell" bundle:nil] forCellReuseIdentifier:ADD_EXTERNAL_CALL_CELL_IDENTIFIER];
    [self.callsTableView registerNib:[UINib nibWithNibName:@"CallCell" bundle:nil] forCellReuseIdentifier:CALL_CELL_IDENTIFIER];
    [self.callsTableView registerNib:[UINib nibWithNibName:@"ContactCell" bundle:nil] forCellReuseIdentifier:CONTACT_CELL_IDENTIFIER];
    self.callsTableView.tableFooterView = [[UIView alloc] init];
    
    self.noCallImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.noCallImageViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.noCallImageViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.noCallImageView.hidden = YES;
    
    self.noCallTitleLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.noCallTitleLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.noCallTitleLabel.font = Design.FONT_MEDIUM34;
    self.noCallTitleLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.noCallTitleLabel.text = TwinmeLocalizedString(@"calls_view_no_call_title", nil);
    self.noCallTitleLabel.hidden = YES;
    
    self.noCallLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.noCallLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.noCallLabel.font = Design.FONT_MEDIUM28;
    self.noCallLabel.textColor = Design.FONT_COLOR_DESCRIPTION;
    self.noCallLabel.text = TwinmeLocalizedString(@"calls_view_no_call_message", nil);
    self.noCallLabel.hidden = YES;
}

- (IBAction)handleNotificationTapGesture:(id)sender {
    DDLogVerbose(@"%@ handleNotificationTapGesture: %@", LOG_TAG, sender);
    
    NotificationViewController *notificationViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"NotificationViewController"];
    [self.navigationController pushViewController:notificationViewController animated:YES];
}

- (IBAction)segmentedControlValueDidChange:(id)sender {
    DDLogVerbose(@"%@ segmentedControlValueDidChange: %@", LOG_TAG, sender);
    
    if (self.segmentedControl.selectedSegmentIndex == 0) {
        self.onlyMissedCalls = NO;
    } else {
        self.onlyMissedCalls = YES;
    }
    
    [self updateCalls];
}

- (void)handleDeleteHistory:(UICall *)uiCall {
    DDLogVerbose(@"%@ handleDeleteHistory: %@", LOG_TAG, uiCall);
    
    if (uiCall) {
        NSInteger count = uiCall.callDescriptors.count;
        for (NSInteger i = 0; i < count; i++) {
            TLCallDescriptor *callDescriptor = uiCall.callDescriptors[i];
            [self.callsService deleteCallDescriptor:callDescriptor];
        }
    }
}

- (void)handleDeleteCallReceiver:(UICallReceiver *)uiCallReceiver {
    DDLogVerbose(@"%@ handleDeleteCallReceiver: %@", LOG_TAG, uiCallReceiver);
    
    if (uiCallReceiver) {
        [self.callsTableView setEditing:NO];
        self.callReceiverToDelete = uiCallReceiver.callReceiver;
        
        NSString *message = [NSString stringWithFormat:@"%@\n%@", TwinmeLocalizedString(@"edit_external_call_view_delete_message", nil), TwinmeLocalizedString(@"edit_external_call_view_delete_confirm_message", nil)];
        
        DeleteConfirmView *deleteConfirmView = [[DeleteConfirmView alloc] init];
        deleteConfirmView.bottomSheetViewDelegate = self;
        deleteConfirmView.deleteConfirmType = DeleteConfirmTypeOriginator;
        [deleteConfirmView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:message avatar:uiCallReceiver.avatar icon:[UIImage imageNamed:@"ActionBarDelete"]];
        [self.tabBarController.view addSubview:deleteConfirmView];
        [deleteConfirmView showConfirmView];
    }
}

 - (void)handleShareCallReceiver:(UICallReceiver *)uiCallReceiver {
    DDLogVerbose(@"%@ handleShareCallReceiver: %@", LOG_TAG, uiCallReceiver);
    
    if (uiCallReceiver) {
        InvitationExternalCallViewController *invitationExternalCallViewController = [[UIStoryboard storyboardWithName:@"ExternalCall" bundle:nil] instantiateViewControllerWithIdentifier:@"InvitationExternalCallViewController"];
        [invitationExternalCallViewController initWithCallReceiver:uiCallReceiver.callReceiver];
        [self.navigationController pushViewController:invitationExternalCallViewController animated:YES];
    }
}

- (void)getPreviousDescriptors {
    DDLogVerbose(@"%@ getPreviousDescriptors", LOG_TAG);
    
    [self.callsService getPreviousDescriptors];
}

- (void)updateCalls {
    DDLogVerbose(@"%@ updateCalls", LOG_TAG);
    
    self.filteredCalls = [self.allCalls filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(TLCallDescriptor *callDescriptor, NSDictionary *bindings) {
        return [self showCall:callDescriptor];
    }]];
    
    [self.uiCalls removeAllObjects];
    
    if (self.filteredCalls.count > 0) {
        TLCallDescriptor *callDescriptor = [self.filteredCalls objectAtIndex:0];
        if (self.filteredCalls.count == 1) {
            UIContact *uiContact = [self.uiContacts objectForKey:callDescriptor.descriptorId.twincodeOutboundId];
            UICall *uiCall = [[UICall alloc]initWithCall:[NSArray arrayWithObject:callDescriptor] uiContact:uiContact];
            [self.uiCalls addObject:uiCall];
        } else {
            NSMutableArray *callsDescriptors = [[NSMutableArray alloc]init];
            [callsDescriptors addObject:callDescriptor];
            for (int i = 1; i < self.filteredCalls.count; i++) {
                TLCallDescriptor *cd = [self.filteredCalls objectAtIndex:i];
                
                if ([self sameCall:callDescriptor callDescriptor2:cd]) {
                    [callsDescriptors addObject:cd];
                } else {
                    UIContact *uiContact = [self.uiContacts objectForKey:callDescriptor.descriptorId.twincodeOutboundId];
                    UICall *uiCall = [[UICall alloc]initWithCall:[NSArray arrayWithArray:callsDescriptors] uiContact:uiContact];
                    [self.uiCalls addObject:uiCall];
                    [callsDescriptors removeAllObjects];
                    [callsDescriptors addObject:cd];
                }
                
                if (i + 1 == self.filteredCalls.count) {
                    UIContact *uiContact = [self.uiContacts objectForKey:cd.descriptorId.twincodeOutboundId];
                    UICall *uiCall = [[UICall alloc]initWithCall:[NSArray arrayWithArray:callsDescriptors] uiContact:uiContact];
                    [self.uiCalls addObject:uiCall];
                } else {
                    callDescriptor = cd;
                }
            }
        }
    }
    
    [self reloadData];
    
    self.resetCallsBarButtonItem.enabled = self.allCalls.count > 0 && self.currentSpace.profile ? YES : NO;
    
    if (self.uiCalls.count == 0 && ![self.callsService isGetDescriptorsDone]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self getPreviousDescriptors];
        });
    }
}

- (BOOL)sameCall:(TLCallDescriptor *)callDescriptor1 callDescriptor2:(TLCallDescriptor *)callDescriptor2 {
    DDLogVerbose(@"%@ sameCall: %@ callDescriptor2: %@", LOG_TAG, callDescriptor1, callDescriptor2);
    
    return [callDescriptor2 isTwincodeOutbound:callDescriptor1.descriptorId.twincodeOutboundId] && callDescriptor2.isVideo == callDescriptor1.isVideo && [self isMissedCall:callDescriptor2] == [self isMissedCall:callDescriptor1];
}

- (BOOL)isMissedCall:(TLCallDescriptor *)callDescriptor {
    DDLogVerbose(@"%@ isMissedCall: %@", LOG_TAG, callDescriptor);
    
    return !callDescriptor.isAccepted && callDescriptor.isIncoming;
}

- (BOOL)showCall:(TLCallDescriptor *)callDescriptor {
    DDLogVerbose(@"%@ showCall: %@", LOG_TAG, callDescriptor);
    
    UIContact *uiContact = [self.uiContacts objectForKey:callDescriptor.descriptorId.twincodeOutboundId];
    if (!uiContact) {
        return NO;
    }
    
    if ((self.onlyMissedCalls && !callDescriptor.isAccepted && callDescriptor.isIncoming) || !self.onlyMissedCalls) {
        return YES;
    }
    
    return NO;
}

- (void)updateUICallReceiver:(TLCallReceiver *)callReceiver avatar:(UIImage *)avatar {
    DDLogVerbose(@"%@ updateUICallReceiver: %@ avatar: %@", LOG_TAG, callReceiver, avatar);
    
    UICallReceiver *uiCallReceiver = nil;

    if (!callReceiver.isTransfer) {
        for (UICallReceiver *lUICallRecevier in self.uiCallReceivers) {
            if ([lUICallRecevier.callReceiver.uuid isEqual:callReceiver.uuid]) {
                uiCallReceiver = lUICallRecevier;
                break;
            }
        }
    } else {
        uiCallReceiver = self.callReceiverTransfer;
    }
    
    
    if (uiCallReceiver)  {
        [uiCallReceiver updateCallReceiver:callReceiver];
    } else {
        uiCallReceiver = [[UICallReceiver alloc] initWithCallReceiver:callReceiver];
        
        if (!callReceiver.isTransfer) {
            BOOL added = NO;
            NSInteger count = self.uiCallReceivers.count;
            for (NSInteger i = 0; i < count; i++) {
                UICallReceiver *lUICallRecevier = self.uiCallReceivers[i];
                if (lUICallRecevier.callReceiver.creationDate < callReceiver.creationDate) {
                    [self.uiCallReceivers insertObject:uiCallReceiver atIndex:i];
                    added = YES;
                    break;
                }
            }
            if (!added) {
                [self.uiCallReceivers addObject:uiCallReceiver];
            }
        } else {
            self.callReceiverTransfer = uiCallReceiver;
        }
    }
    
    
    void (^setAvatar)(UIImage *) = ^(UIImage *image) {
        uiCallReceiver.avatar = image;
        UIContact *uiContact = [self.uiContacts objectForKey:callReceiver.uuid];
        if (uiContact) {
            uiContact.avatar = image;
        }
        [self refreshTable];
    };
    
    if (avatar) {
        setAvatar(avatar);
    } else {
        [self.callsService getImageWithCallReceiver:callReceiver withBlock:setAvatar];
    }
}

- (void)startAudioCallWithPermissionCheck {
    DDLogVerbose(@"%@ startAudioCallWithPermissionCheck", LOG_TAG);
    
    AVAudioSessionRecordPermission audioSessionRecordPermission = [DeviceAuthorization deviceMicrophonePermissionStatus];
    switch (audioSessionRecordPermission) {
        case AVAudioSessionRecordPermissionUndetermined: {
            [[AVAudioSession sharedInstance] requestRecordPermission:^(BOOL granted) {
                if (granted) {
                    dispatch_async(dispatch_get_main_queue(), ^(void) {
                        [self startAudioCallViewController];
                    });
                }
            }];
            break;
        }
            
        case AVAudioSessionRecordPermissionDenied:
            [DeviceAuthorization showMicrophoneSettingsAlertInController:self];
            break;
            
        case AVAudioSessionRecordPermissionGranted: {
            dispatch_async(dispatch_get_main_queue(), ^(void) {
                [self startAudioCallViewController];
            });
            break;
        }
    }
}

- (void)startAudioCallViewController {
    DDLogVerbose(@"%@ startAudioCallViewController", LOG_TAG);
    
    CallViewController *callViewController = (CallViewController *)[[UIStoryboard storyboardWithName:@"Call" bundle:nil] instantiateViewControllerWithIdentifier:@"CallViewController"];
    [callViewController startCallWithOriginator:self.callOriginator isVideoCall:NO isCertifyCall:NO];
    [self.navigationController pushViewController:callViewController animated:YES];
}

- (void)startVideoCallWithPermissionCheck {
    DDLogVerbose(@"%@ startVideoCallWithPermissionCheck", LOG_TAG);
    
    AVAuthorizationStatus cameraAuthorizationStatus = [DeviceAuthorization deviceCameraAuthorizationStatus];
    switch (cameraAuthorizationStatus) {
        case AVAuthorizationStatusNotDetermined: {
            [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
                if (granted) {
                    AVAudioSessionRecordPermission audioSessionRecordPermission = [DeviceAuthorization deviceMicrophonePermissionStatus];
                    switch (audioSessionRecordPermission) {
                        case AVAudioSessionRecordPermissionUndetermined: {
                            [[AVAudioSession sharedInstance] requestRecordPermission:^(BOOL granted) {
                                if (granted) {
                                    dispatch_async(dispatch_get_main_queue(), ^(void) {
                                        [self startVideoCallViewController];
                                    });
                                }
                            }];
                            break;
                        }
                            
                        case AVAudioSessionRecordPermissionDenied:
                            [DeviceAuthorization showMicrophoneCameraSettingsAlertInController:self];
                            break;
                            
                        case AVAudioSessionRecordPermissionGranted: {
                            dispatch_async(dispatch_get_main_queue(), ^(void) {
                                [self startVideoCallViewController];
                            });
                            break;
                        }
                    }
                }
            }];
            break;
        }
            
        case AVAuthorizationStatusRestricted:
        case AVAuthorizationStatusDenied:
            [DeviceAuthorization showMicrophoneCameraSettingsAlertInController:self];
            break;
            
        case AVAuthorizationStatusAuthorized: {
            AVAudioSessionRecordPermission audioSessionRecordPermission = [DeviceAuthorization deviceMicrophonePermissionStatus];
            switch (audioSessionRecordPermission) {
                case AVAudioSessionRecordPermissionUndetermined: {
                    [[AVAudioSession sharedInstance] requestRecordPermission:^(BOOL granted) {
                        if (granted) {
                            dispatch_async(dispatch_get_main_queue(), ^(void) {
                                [self startVideoCallViewController];
                            });
                        }
                    }];
                    break;
                }
                    
                case AVAudioSessionRecordPermissionDenied:
                    [DeviceAuthorization showMicrophoneCameraSettingsAlertInController:self];
                    break;
                    
                case AVAudioSessionRecordPermissionGranted: {
                    dispatch_async(dispatch_get_main_queue(), ^(void) {
                        [self startVideoCallViewController];
                    });
                    break;
                }
            }
            break;
        }
    }
}

- (void)startVideoCallViewController {
    DDLogVerbose(@"%@ startVideoCallViewController", LOG_TAG);
    
    CallViewController *callViewController = (CallViewController *)[[UIStoryboard storyboardWithName:@"Call" bundle:nil] instantiateViewControllerWithIdentifier:@"CallViewController"];
    [callViewController startCallWithOriginator:self.callOriginator isVideoCall:YES isCertifyCall:NO];
    [self.navigationController pushViewController:callViewController animated:YES];
}

- (void)handleResetTapGesture:(UIButton *)sender {
    DDLogVerbose(@"%@ handleResetTapGesture: %@", LOG_TAG, sender);
    
    if (self.allCalls.count > 0) {
        [self.callsService getImageWithProfile:self.currentSpace.profile withBlock:^(UIImage *image) {
            DeleteConfirmView *deleteConfirmView = [[DeleteConfirmView alloc] init];
            deleteConfirmView.bottomSheetViewDelegate = self;
            deleteConfirmView.deleteConfirmType = DeleteConfirmTypeHistory;
            NSString *message = [NSString stringWithFormat:@"%@\n\n%@", TwinmeLocalizedString(@"application_operation_irreversible", nil), TwinmeLocalizedString(@"calls_view_reset", nil)];
            [deleteConfirmView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:message avatar:image icon:[UIImage imageNamed:@"ActionBarDelete"]];
            [deleteConfirmView setConfirmTitle:TwinmeLocalizedString(@"calls_view_reset_title", nil)];
            
            [self.tabBarController.view addSubview:deleteConfirmView];
            [deleteConfirmView showConfirmView];
        }];
    }
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    self.noCallTitleLabel.font = Design.FONT_MEDIUM34;
    self.noCallLabel.font = Design.FONT_MEDIUM28;
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.noCallLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.view.backgroundColor = Design.WHITE_COLOR;
    self.noCallTitleLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.noCallLabel.textColor = Design.FONT_COLOR_DESCRIPTION;
    self.view.backgroundColor = Design.WHITE_COLOR;

    if (@available(iOS 26.0, *)) {
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.BLACK_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateNormal];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.MAIN_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateSelected];
    } else {
        self.segmentedControl.tintColor = [UIColor whiteColor];
        self.segmentedControl.selectedSegmentTintColor = [UIColor whiteColor];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, [UIColor whiteColor], NSForegroundColorAttributeName, nil] forState:UIControlStateNormal];
        [self.segmentedControl setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys: Design.FONT_REGULAR32, NSFontAttributeName, Design.MAIN_COLOR, NSForegroundColorAttributeName, nil] forState:UIControlStateSelected];
    }
    
    for (UITableViewCell *cell in self.callsTableView.visibleCells) {
        if ([cell isKindOfClass:[CallCell class]]) {
            CallCell *callCell = (CallCell *)cell;
            [callCell updateColor];
        } else if ([cell isKindOfClass:[ContactCell class]]) {
            ContactCell *contactCell = (ContactCell *)cell;
            [contactCell updateColor];
        } else if ([cell isKindOfClass:[AddExternalCallCell class]]) {
            AddExternalCallCell *addExternalCallCell = (AddExternalCallCell *)cell;
            [addExternalCallCell bindWithTitle:TwinmeLocalizedString(@"calls_view_create_call_link_title", nil)
                                      subTitle:TwinmeLocalizedString(@"calls_view_create_call_link_subtitle", nil)];
            [addExternalCallCell updateColor];
        }
    }

    for (NSInteger section = TRANSFER_CALL_SECTION; section < CALLS_VIEW_SECTION_COUNT; section++) {
        UITableViewHeaderFooterView *headerView = [self.callsTableView headerViewForSection:section];
        if ([headerView isKindOfClass:[SectionCallView class]]) {
            SectionCallView *sectionCallView = (SectionCallView *)headerView;
            [sectionCallView updateColor];
        }
    }
}

- (void)deleteOriginator:(nonnull id<TLOriginator>)originator {
    DDLogVerbose(@"%@ deleteContact: %@", LOG_TAG, originator);
    
    if (originator.uuid) {
        [self.uiContacts removeObjectForKey:originator.uuid];
    }
    
    if (originator.twincodeOutboundId) {
        [self.uiContacts removeObjectForKey:originator.twincodeOutboundId];
    }
    
    if (originator.peerTwincodeOutboundId) {
        [self.uiContacts removeObjectForKey:originator.peerTwincodeOutboundId];
    }
    
    [self updateCalls];
}

- (void)callAgain {
    DDLogVerbose(@"%@ callAgain", LOG_TAG);

    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    BOOL isCallReceiver = [self.callOriginator isKindOfClass:[TLCallReceiver class]];
    if (!isCallReceiver && self.callOriginator.isGroup && ![delegate.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall]) {
        PremiumFeatureConfirmView *premiumFeatureConfirmView = [[PremiumFeatureConfirmView alloc] init];
        premiumFeatureConfirmView.bottomSheetViewDelegate = self;
        [premiumFeatureConfirmView initWithPremiumFeature:[[UIPremiumFeature alloc]initWithFeatureType:FeatureTypeGroupCall spaceSettings:[self currentSpaceSettings]] parentViewController:self.tabBarController];
        [self.tabBarController.view addSubview:premiumFeatureConfirmView];
        [premiumFeatureConfirmView showConfirmView];
    } else if ((!self.callDescriptor.isVideo && self.callOriginator.capabilities.hasAudio) || (self.callDescriptor.isVideo && self.callOriginator.capabilities.hasVideo)) {
        
        if (!isCallReceiver && self.callOriginator.isGroup) {
            [self.callsService getImageWithGroup:self.callOriginator withBlock:^(UIImage *image) {
                [self showCallAgainConfirmView:image];
            }];
        } else {
            [self.callsService getImageWithContact:self.callOriginator withBlock:^(UIImage *image) {
                [self showCallAgainConfirmView:image];
            }];
        }
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *window = [self currentWindow];
            if (window) {
                [window makeToast:TwinmeLocalizedString(@"application_not_authorized_operation_by_your_contact",nil)];
            }
            
        });
    }
}

- (BOOL)hasSchedule {
    DDLogVerbose(@"%@ hasSchedule", LOG_TAG);
    
    if (self.callOriginator.capabilities.schedule && self.callOriginator.capabilities.schedule.enabled) {
        return ![self.callOriginator.capabilities.schedule isNowInRange];
    }
    
    return NO;
}

- (void)showSchedule {
    DDLogVerbose(@"%@ showSchedule", LOG_TAG);
    
    NSString *message = @"";
    
    TLSchedule *schedule = self.callOriginator.capabilities.schedule;
    
    if (schedule && schedule.timeRanges.count > 0) {
        if ([schedule.timeRanges[0] isKindOfClass:[TLWeeklyTimeRange class]]) {
            TLWeeklyTimeRange *weeklyTimeRange = (TLWeeklyTimeRange *)[schedule.timeRanges objectAtIndex:0];
                     
            TLTime *scheduleStartTime = weeklyTimeRange.start;
            TLTime *scheduleEndTime = weeklyTimeRange.end;
            
            NSDateFormatter *dateFormatter = [[NSDateFormatter alloc]init];
            NSMutableString *validityMessage = [[NSMutableString alloc] initWithString:@""];
            [validityMessage appendString:TwinmeLocalizedString(@"show_call_view_settings_start", nil)];
            [validityMessage appendString:@" : "];
            [validityMessage appendString:[scheduleStartTime formatTime]];
            [validityMessage appendString:@"\n"];
            [validityMessage appendString:TwinmeLocalizedString(@"show_call_view_settings_end", nil)];
            [validityMessage appendString:@" : "];
            [validityMessage appendString:[scheduleEndTime formatTime]];
            [validityMessage appendString:@"\n\n"];
            
            NSArray<NSString *> *symbols = dateFormatter.weekdaySymbols;
            
            for (NSNumber *dayOfWeek in weeklyTimeRange.days) {
                NSString *dayString = @"";
                switch ([dayOfWeek intValue]) {
                    case MONDAY:
                        dayString = symbols[1];
                        break;
                    case TUESDAY:
                        dayString = symbols[2];
                        break;
                    case WEDNESDAY:
                        dayString = symbols[3];
                        break;
                    case THURSDAY:
                        dayString = symbols[4];
                        break;
                    case FRIDAY:
                        dayString = symbols[5];
                        break;
                    case SATURDAY:
                        dayString = symbols[6];
                        break;
                    case SUNDAY:
                        dayString = symbols[0];
                        break;
                }
                
                if (![dayString isEqualToString:@""]) {
                    [validityMessage appendString:dayString];
                    [validityMessage appendString:@"\n"];
                }
                
                message = [validityMessage description];
            }
        } else {
            TLDateTimeRange *dateTimeRange = (TLDateTimeRange *)[schedule.timeRanges objectAtIndex:0];
                    
            TLDateTime *start = dateTimeRange.start;
            TLDateTime *end = dateTimeRange.end;
            if ([start.date isEqual:end.date]) {
                message = [NSString stringWithFormat:TwinmeLocalizedString(@"show_call_view_schedule_from_to", nil), [start.date formatDate], [start.time formatTime], [end.time formatTime]];
            } else {
                message = [NSString stringWithFormat:@"%@ %@", [start formatDateTime], [end formatDateTime]];
            }
        }
    } else {
        message = TwinmeLocalizedString(@"show_call_view_schedule_message", nil);
    }
                
    AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
    alertMessageView.alertMessageViewDelegate = self;
    [alertMessageView initWithTitle:TwinmeLocalizedString(@"show_call_view_schedule_call", nil) message:message];
    [self.tabBarController.view addSubview:alertMessageView];
    [alertMessageView showAlertView];
}

- (void)showCallAgainConfirmView:(UIImage *)avatar {
    DDLogVerbose(@"%@ callAgain", LOG_TAG);
    
    CallAgainConfirmView *callAgainConfirmView = [[CallAgainConfirmView alloc] init];
    callAgainConfirmView.bottomSheetViewDelegate = self;
    
    NSString *message = TwinmeLocalizedString(@"conversation_view_audio_call", nil);
    UIImage *icon = [UIImage imageNamed:@"AudioCall"];
    if (self.callDescriptor.isVideo) {
        message = TwinmeLocalizedString(@"conversation_view_video_call", nil);
        icon = [UIImage imageNamed:@"VideoCall"];
    }
    
    [callAgainConfirmView initWithTitle:self.callOriginator.name message:message avatar:avatar icon:icon];
    
    [self.tabBarController.view addSubview:callAgainConfirmView];
    [callAgainConfirmView showConfirmView];
}

- (nullable TLDateTime *)getExpireDateTime:(nonnull TLCallReceiver *)callReceiver {
    DDLogVerbose(@"%@ getExpireDateTime: %@", LOG_TAG, callReceiver);
    
    if (callReceiver.capabilities.linkValidity == TLLinkValiditySingleUse) {
        if (callReceiver.capabilities.schedule && callReceiver.capabilities.schedule.timeRanges.count > 0) {
            if ([callReceiver.capabilities.schedule.timeRanges[0] isKindOfClass:[TLDateTimeRange class]]) {
                TLDateTimeRange *dateTimeRange = (TLDateTimeRange *)[callReceiver.capabilities.schedule.timeRanges objectAtIndex:0];
                TLDateTime *endDateTime = dateTimeRange.end;
                
                NSCalendar *calendar = [NSCalendar currentCalendar];
                NSCalendarUnit calendarUnit = NSCalendarUnitYear | NSCalendarUnitMonth |  NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute;
    
                NSDateComponents *dateComponents = [[NSDateComponents alloc] init];
                dateComponents.day = endDateTime.date.day;
                dateComponents.month = endDateTime.date.month;
                dateComponents.year = endDateTime.date.year;
                dateComponents.hour = endDateTime.time.hour;
                dateComponents.minute = endDateTime.time.minute;
                
                NSDate *expireDateFromComponents = [calendar dateFromComponents:dateComponents];
                expireDateFromComponents = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:expireDateFromComponents options:0];
                dateComponents = [calendar components:calendarUnit fromDate:expireDateFromComponents];

                TLDate *expireDate = [[TLDate alloc]initWithYear:(int)dateComponents.year month:(int)dateComponents.month day:(int)dateComponents.day];
                TLTime *expireTime = [[TLTime alloc] initWithHour:(int)dateComponents.hour minute:(int)dateComponents.minute];
                TLDateTime *expireDateTime = [[TLDateTime alloc] initWithDate:expireDate time:expireTime];
                
                return expireDateTime;
            }
        }
    }
    
    return nil;
}


- (void)reloadData {
    DDLogVerbose(@"%@ reloadData", LOG_TAG);

    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadData];
        });
        return;
    }

    if (self.displayAllCallReceiver || self.uiCallReceivers.count <= NB_CALL_RECEIVER) {
        self.nbCallReceivers = (int) self.uiCallReceivers.count;
    } else {
        self.nbCallReceivers = NB_CALL_RECEIVER;
    }
    
    [self.callsTableView reloadData];

    if (self.filteredCalls.count == 0 && self.uiCallReceivers.count == 0 && !self.callReceiverTransfer) {
        self.noCallImageView.hidden = NO;
        self.noCallTitleLabel.hidden = NO;
        self.noCallLabel.hidden = NO;
        self.view.backgroundColor = Design.WHITE_COLOR;
        if (!self.currentSpace.profile) {
            self.noCallImageViewTopConstraint.constant = (DESIGN_NO_CALL_MARGIN_TOP * Design.HEIGHT_RATIO);
        } else {
            self.noCallImageViewTopConstraint.constant = (DESIGN_NO_CALL_MARGIN_TOP * Design.HEIGHT_RATIO) + Design.SETTING_SECTION_HEIGHT;
        }
    } else if (!self.currentSpace.profile) {
        self.noCallImageViewTopConstraint.constant = (DESIGN_NO_CALL_MARGIN_TOP * Design.HEIGHT_RATIO);
        self.noCallImageView.hidden = NO;
        self.noCallTitleLabel.hidden = NO;
        self.noCallLabel.hidden = NO;
        self.view.backgroundColor = Design.WHITE_COLOR;
    } else {
        self.noCallImageView.hidden = YES;
        self.noCallTitleLabel.hidden = YES;
        self.noCallLabel.hidden = YES;
        self.view.backgroundColor = Design.WHITE_COLOR;
    }
}


- (void)updateCurrentSpace {
    DDLogVerbose(@"%@ updateCurrentSpace", LOG_TAG);
    
    [self setLeftBarButtonItem:self.callsService profile:self.currentSpace.profile];
    
    [self updateColor];
}

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.callsTableView reloadData];
        });
    }
}

@end
