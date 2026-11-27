/*
 *  Copyright (c) 2021-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <CocoaLumberjack.h>

#import <LocalAuthentication/LocalAuthentication.h>
#import <UniformTypeIdentifiers/UTCoreTypes.h>
#import <UniformTypeIdentifiers/UTType.h>

#import <Twinlife/TLTwinlife.h>
#import <Twinlife/TLConfigIdentifier.h>

#import <Twinme/TLTwinmeAttributes.h>
#import <Twinme/TLMessage.h>
#import <Twinme/TLTyping.h>
#import <Twinme/TLOriginator.h>
#import <Twinme/TLContact.h>
#import <Twinme/TLProfile.h>
#import <Twinme/TLSpace.h>
#import <Twinme/TLGroup.h>
#import <Twinme/TLTwinmeApplication.h>
#import <Twinme/TLTwinmeContext.h>

#import <UIKit/UIKit.h>

#import "ShareExtensionViewController.h"
#import "ShareExtensionSpaceViewController.h"
#import <Utils/NSString+Utils.h>

#import "ShareExtensionContactCell.h"
#import "ShareExtensionHeaderView.h"
#import "ShareExtensionSelectedCell.h"

#import "DesignExtension.h"

#import "ShareExtensionService.h"

#import "ShareExtensionSpace.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#define DATA_CHUNK_SIZE (64 * 1024)
#define PROPERTY_DEFAULT_MESSAGE_SETTINGS @"DefaultMessageSettings"
#define SCREEN_LOCK @"ScreenLock"

static CGFloat DESIGN_RIGHT_BUTTON_WIDTH = 70.0;
static CGFloat DESIGN_RIGHT_BUTTON_HEIGHT = 44.0;
static CGFloat DESIGN_AVATAR_HEIGHT = 36.0;

@interface UIContact : NSObject

@property (nonatomic, nonnull) id<TLOriginator> contact;
@property (nonatomic, nonnull) NSString *name;
@property (nonatomic, nonnull) UIImage *avatar;

- (nonnull instancetype)initWithContact:(nonnull id<TLOriginator>)contact;

- (void)setContact:(nonnull id<TLOriginator>)contact;

- (void)updateAvatar:(nonnull UIImage *)avatar;

- (BOOL)isCertified;

@end

@implementation UIContact : NSObject

- (instancetype)initWithContact:(id<TLOriginator>)contact {
    
    self = [super init];
    
    if (self) {
        _contact = contact;
        _name = _contact.name;
        _avatar = [TLContact ANONYMOUS_AVATAR];
    }
    return self;
}

- (void)setContact:(id<TLOriginator>)contact {
    
    _contact = contact;
    
    self.name = _contact.name;
}

- (void)updateAvatar:(UIImage *)avatar {
    
    self.avatar = avatar;
}

- (BOOL)isCertified {
    
    if ([(NSObject *)self.contact isKindOfClass:[TLContact class]]) {
        TLContact *c = (TLContact *)self.contact;
        return [c certificationLevel] == TLCertificationLevel4;
    } else {
        return NO;
    }
}

@end




static NSString *SHARE_EXTENSION_CONTACT_CELL_IDENTIFIER = @"ShareExtensionContactCellIdentifier";
static NSString *SHARE_EXTENSION_HEADER_VIEW_IDENTIFIER = @"ShareExtensionHeaderViewIdentifier";
static NSString *SHARE_EXTENSION_SELECTED_CELL_IDENTIFIER = @"ShareExtensionSelectedCellIdentifier";

static CGFloat DESIGN_SECTION_HEIGHT = 110;
static CGFloat DESIGN_CELL_HEIGHT = 124;
static CGFloat DESIGN_COLLECTION_CELL_HEIGHT = 116;

static const int SHARE_VIEW_SECTION_COUNT = 2;

static const int CONTACTS_VIEW_SECTION = 0;
static const int GROUPS_VIEW_SECTION = 1;

//
// Interface: ShareExtensionViewController
//

@interface ShareExtensionViewController () <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate, UICollectionViewDataSource, ShareExtensionServiceDelegate, ShareExtensionSpaceDelegate>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewBottomConstraint;
@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *separatorView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *bottomViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *bottomViewBottomConstraint;
@property (weak, nonatomic) IBOutlet UIView *bottomView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *selectedCollectionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *selectedCollectionViewTopConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *selectedCollectionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *sendView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *sendImageView;

@property (nonatomic) UIActivityIndicatorView *activityIndicatorView;
@property (nonatomic) UIBarButtonItem *cancelBarButtonItem;
@property (nonatomic) UISearchController *searchController;
@property (nonatomic) UIImageView *avatarImageView;
@property (nonatomic) UILabel *avatarLabel;

@property (nonatomic) BOOL uiInitialized;
@property (nonatomic) BOOL keyboardHidden;
@property (nonatomic) NSMutableArray *uiContacts;
@property (nonatomic) NSMutableArray *uiGroups;
@property (nonatomic) NSMutableArray *uiSpaces;
@property (nonatomic) NSMutableArray<UIContact *> *uiSelectedContact;
@property (nonatomic) NSMutableArray<UIContact *> *pendingShareContacts;

@property (nonatomic) NSMutableArray *contents;
@property (nonatomic) BOOL messageCopyAllowed;
@property (nonatomic) BOOL refreshTableScheduled;

@property (nonatomic) NSIndexPath *selectedIndexPath;
@property (nonatomic) ShareExtensionService *shareService;
@property (nonatomic) id<TLOriginator> contact;

@property (nonatomic) TLSpace *currentSpace;
@property (nonatomic) int currentItem;
@property (nonatomic) BOOL unlockScreen;
@property (nonatomic) BOOL finishWithAction;
@property (nonatomic) BOOL sending;
@property (nonatomic) BOOL startSelectSpace;

@property (nonatomic) NSString *previewPath;

@property (nonatomic) NSURL *shareURL;


@end

//
// Implementation: ShareExtensionViewController
//

#undef LOG_TAG
#define LOG_TAG @"ShareExtensionViewController"

@implementation ShareExtensionViewController

#pragma mark - UIViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _uiContacts = [[NSMutableArray alloc] init];
        _uiGroups = [[NSMutableArray alloc] init];
        _uiSpaces = [[NSMutableArray alloc] init];
        _uiSelectedContact = [[NSMutableArray alloc] init];
        _messageCopyAllowed = NO;
        _refreshTableScheduled = NO;
        _keyboardHidden = YES;
        _currentItem = 0;
        _unlockScreen = NO;
        _finishWithAction = NO;
        _contents = [[NSMutableArray alloc]init];
        _shareService = [ShareExtensionService instance];
        _shareService.shareExtensionServiceDelegate = self;
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self setupDirectory];
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES":@"NO");
    
    [super viewWillAppear:animated];
    
    self.startSelectSpace = NO;
    
    if ([self showLockScreen] && !self.unlockScreen) {
        LAContext *context = [[LAContext alloc] init];
        
        NSError *error = nil;
        if ([context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&error]) {
            [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:TwinmeLocalizedString(@"lock_screen_view_local_authentication", nil) reply:^(BOOL success, NSError *error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (success) {
                        self.unlockScreen = YES;
                        [self.shareService start];
                    } else {
                        switch ([error code]) {
                            case kLAErrorAuthenticationFailed:
                                break;
                                
                            case kLAErrorUserCancel:
                                break;
                                
                            case kLAErrorUserFallback:
                                break;
                                
                            case kLAErrorTouchIDNotEnrolled:
                                break;
                                
                            case kLAErrorPasscodeNotSet:
                                break;
                                
                            default:
                                break;
                        }
                    }
                });
            }];
        }
    } else {
        [self.shareService start];
    }
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES":@"NO");
    
    [super viewWillDisappear:animated];
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
    
    if (!self.finishWithAction && !self.startSelectSpace) {
        [self.uiContacts removeAllObjects];
        [self.uiGroups removeAllObjects];
        [self refreshTable];
        self.contact = nil;

        // Stop the twinlife framework and acknowledge the shared content only when we are ready to suspend.
        [self.shareService stopWithCompletionHandler:^(TLBaseServiceErrorCode errorCode) {
            NSError *error = [[NSError alloc]initWithDomain:[[NSBundle mainBundle] bundleIdentifier] code:0 userInfo:nil];
            [self.extensionContext cancelRequestWithError:error];
        }];
    }
}

- (void)viewSafeAreaInsetsDidChange {
    DDLogVerbose(@"%@ viewSafeAreaInsetsDidChange", LOG_TAG);
    
    [super viewSafeAreaInsetsDidChange];
    
    if (self.keyboardHidden) {
        self.bottomViewBottomConstraint.constant = 0;
        [self updateBottomHeight];
    }
}

- (void)keyboardWillShow:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillShow: %@", LOG_TAG, notification);
    
    if (!self.keyboardHidden) {
        return;
    }
    
    self.keyboardHidden = NO;
    NSDictionary *info = [notification userInfo];
    CGRect keyboardFrame = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect keyboardFrameInView = [self.view convertRect:keyboardFrame fromView:nil];
    CGRect intersection = CGRectIntersection(self.view.bounds, keyboardFrameInView);

    CGFloat keyboardOverlap = CGRectIsNull(intersection) ? 0.0f : CGRectGetHeight(intersection);
    self.bottomViewBottomConstraint.constant = keyboardOverlap;
    [self updateBottomHeight];
}

- (void)keyboardWillHide:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillHide: %@", LOG_TAG, notification);
    
    self.keyboardHidden = YES;
    
    self.bottomViewBottomConstraint.constant = 0;
    [self updateBottomHeight];
}

#pragma mark - ShareExtensionServiceDelegate

- (void)onGetCurrentSpace:(TLSpace *)space {
    DDLogVerbose(@"%@ onGetCurrentSpace: %@", LOG_TAG, space);
    
    self.currentSpace = space;
    
    [self updateSpace];
}

- (void)onGetSpaces:(NSArray<TLSpace *> *)spaces {
    DDLogVerbose(@"%@ onGetContacts: %@", LOG_TAG, spaces);
    
    [self.uiSpaces removeAllObjects];
    for (TLSpace *space in spaces) {
        [self updateUISpace:space avatar:nil];
    }
}

- (void)onUpdateSpace:(nonnull TLSpace *)space avatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ onUpdateSpace: %@ avatar: %@", LOG_TAG, space, avatar);
    
    [self updateUISpace:space avatar:avatar];
    [self reloadContactTableData];
}

- (void)onGetContacts:(NSArray<TLContact *> *)contacts {
    DDLogVerbose(@"%@ onGetContacts: %@", LOG_TAG, contacts);
    
    self.refreshTableScheduled = YES;
    [self.uiContacts removeAllObjects];
    for (TLContact *contact in contacts) {
        [self updateUIContact:contact avatar:nil];
    }
    [self reloadContactTableData];
}

- (void)onUpdateContact:(nonnull TLContact *)contact avatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ onUpdateContact: %@ avatar: %@", LOG_TAG, contact, avatar);
    
    self.refreshTableScheduled = YES;
    [self updateUIContact:contact avatar:avatar];
    [self reloadContactTableData];
}

- (void)onGetGroups:(NSArray *)groups {
    DDLogVerbose(@"%@ onGetGroups: %@", LOG_TAG, groups);
    
    self.refreshTableScheduled = YES;
    [self.uiGroups removeAllObjects];
    for (TLGroup *group in groups) {
        if ([self.shareService hasConversationActive:group]) {
            [self updateUIGroup:group avatar:nil];
        }
    }
    [self reloadContactTableData];
}

- (void)onUpdateGroup:(nonnull TLGroup *)group avatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ onUpdateGroup: %@ avatar: %@", LOG_TAG, group, avatar);
    
    self.refreshTableScheduled = YES;
    if ([self.shareService hasConversationActive:group]) {
        [self updateUIGroup:group avatar:avatar];
    }
    [self reloadContactTableData];
}

- (void)onGetConversation:(id<TLConversation>)conversation {
    DDLogVerbose(@"%@ onGetConversation: %@", LOG_TAG, conversation);
    
    if (self.contents.count > 0) {
          
        BOOL sendMessage = NO;
        for (id object in self.contents) {
            if ([object isKindOfClass:[NSString class]]) {
                sendMessage = YES;
                NSString *message = (NSString *)object;
                [self.shareService pushMessage:message copyAllowed:self.messageCopyAllowed];
            }
        }
        
        if (!sendMessage) {
            [self onShareCompleted];
        }
    }
}

-(BOOL)openURL:(NSURL *)url {
    DDLogVerbose(@"%@ openURL: %@", LOG_TAG, url);
    
    UIResponder * responder = self;
    while (responder != nil) {
        if ([responder isKindOfClass:[UIApplication class]]) {
            UIApplication * application = (UIApplication *) responder;
            if (application != nil) {
                [application openURL:url options:@{} completionHandler:nil];
                return YES;
            }
        }
        responder = [responder nextResponder];
    }
    
    return NO;
}

- (void)onShareCompleted {
    DDLogVerbose(@"%@ onShareCompleted", LOG_TAG);
    
    if (self.pendingShareContacts.count > 0) {
        UIContact *selectedContact = [self.pendingShareContacts objectAtIndex:0];
        [self.pendingShareContacts removeObjectAtIndex:0];
        TLSpaceSettings *spaceSettings = selectedContact.contact.space.settings;
        if ([selectedContact.contact.space.settings getBooleanWithName:PROPERTY_DEFAULT_MESSAGE_SETTINGS defaultValue:YES]) {
            spaceSettings = [self.shareService getDefaultSpaceSettings];
        }
        
        self.messageCopyAllowed = spaceSettings.messageCopyAllowed;
        self.contact = selectedContact.contact;
        
        if (selectedContact.contact.isGroup) {
            [self.shareService getConversationWithGroup:(TLGroup *)selectedContact.contact];
        } else {
            [self.shareService getConversationWithContact:(TLContact *)selectedContact.contact];
        }
        
        return;
    }
    
    [self.activityIndicatorView stopAnimating];
    
    BOOL fileToSend = NO;
    if (self.contents.count > 0) {
        for (id object in self.contents) {
            if ([object isKindOfClass:[NSURL class]]) {
                fileToSend = YES;
                break;
            }
        }
    }
    
    if (self.shareURL) {
        [self openURL:self.shareURL];
    }
    
    self.finishWithAction = YES;
    
    [self.uiSelectedContact removeAllObjects];
    [self.uiContacts removeAllObjects];
    [self.uiGroups removeAllObjects];
    [self refreshTable];
    self.contact = nil;
    
    // Stop the twinlife framework and acknowledge the shared content only when we are ready to suspend.
    [self.shareService stopWithCompletionHandler:^(TLBaseServiceErrorCode errorCode) {
        [self.extensionContext completeRequestReturningItems:@[] completionHandler:nil];
    }];
}

#pragma mark - UISearchBarDelegate

- (void)didSelectSpace:(TLSpace *)space {
    DDLogVerbose(@"%@ didSelectSpace: %@", LOG_TAG, space);
    
    [self.shareService setCurrentSpace:space];
    self.currentSpace = space;
    
    [self updateSpace];
}

- (void)cancelSelectSpace {
    DDLogVerbose(@"%@ cancelSelectSpace", LOG_TAG);
    
    [self.uiContacts removeAllObjects];
    [self.uiGroups removeAllObjects];
    [self refreshTable];
    self.contact = nil;

    // Stop the twinlife framework and acknowledge the shared content only when we are ready to suspend.
    [self.shareService stopWithCompletionHandler:^(TLBaseServiceErrorCode errorCode) {
        NSError *error = [[NSError alloc]initWithDomain:[[NSBundle mainBundle] bundleIdentifier] code:0 userInfo:nil];
        [self.extensionContext cancelRequestWithError:error];
    }];
}

#pragma mark - Private

- (void)updateUIContact:(TLContact *)contact avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ updateUIContact: %@ avatar: %@", LOG_TAG, contact, avatar);
    
    UIContact *uiContact = nil;
    for (UIContact *lUIContact in self.uiContacts) {
        if ([lUIContact.contact.uuid isEqual:contact.uuid]) {
            uiContact = lUIContact;
            break;
        }
    }
    
    // TBD Sort using id order when name are equals
    if (uiContact)  {
        [self.uiContacts removeObject:uiContact];
        [uiContact setContact:contact];
    } else {
        uiContact = [[UIContact alloc] initWithContact:contact];
    }
    if (!avatar && [contact hasPeer]) {
        [self.shareService getImageWithContact:contact withBlock:^(UIImage *image) {
            [uiContact updateAvatar:image];
            [self refreshTable];
        }];
    } else if (avatar) {
        [uiContact updateAvatar:avatar];
    }
    
    BOOL added = NO;
    NSInteger count = self.uiContacts.count;
    for (NSInteger i = 0; i < count; i++) {
        UIContact *lUIContact = self.uiContacts[i];
        if ([lUIContact.name caseInsensitiveCompare:uiContact.name] == NSOrderedDescending) {
            [self.uiContacts insertObject:uiContact atIndex:i];
            added = YES;
            break;
        }
    }
    if (!added) {
        [self.uiContacts addObject:uiContact];
    }
}

- (void)updateUIGroup:(nonnull TLGroup *)group avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ updateUIGroup: %@ avatar: %@", LOG_TAG, group, avatar);
    
    UIContact *uiContact = nil;
    for (UIContact *lUIContact in self.uiGroups) {
        if ([lUIContact.contact.uuid isEqual:group.uuid]) {
            uiContact = lUIContact;
            break;
        }
    }
    
    // TBD Sort using id order when name are equals
    if (uiContact)  {
        [self.uiGroups removeObject:uiContact];
        [uiContact setContact:group ];
    } else {
        uiContact = [[UIContact alloc] initWithContact:group];
    }
    if (!avatar) {
        [self.shareService getImageWithGroup:group withBlock:^(UIImage *image) {
            [uiContact updateAvatar:image];
            [self refreshTable];
        }];
    } else {
        [uiContact updateAvatar:avatar];
    }
    
    BOOL added = NO;
    NSInteger count = self.uiGroups.count;
    for (NSInteger i = 0; i < count; i++) {
        UIContact *lUIContact = self.uiGroups[i];
        if ([lUIContact.name caseInsensitiveCompare:uiContact.name] == NSOrderedDescending) {
            [self.uiGroups insertObject:uiContact atIndex:i];
            added = YES;
            break;
        }
    }
    if (!added) {
        [self.uiGroups addObject:uiContact];
    }
}

- (void)updateUISpace:(nonnull TLSpace *)space avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ updateUISpace: %@", LOG_TAG, space);
    
    ShareExtensionSpace *uiSpace = nil;
    for (ShareExtensionSpace *lUISpace in self.uiSpaces) {
        if ([lUISpace.space.uuid isEqual:space.uuid]) {
            uiSpace = lUISpace;
            break;
        }
    }
    
    // TBD Sort using id order when name are equals
    if (uiSpace)  {
        [self.uiSpaces removeObject:uiSpace];
        [uiSpace setSpace:space];
    } else {
        uiSpace = [[ShareExtensionSpace alloc] initWithSpace:space];
    }
    if (!avatar) {
        [self.shareService getImageWithSpace:space withBlock:^(UIImage *image) {
            [uiSpace updateAvatar:image];
            [self refreshTable];
        }];
    } else {
        [uiSpace updateAvatar:avatar];
    }
    
    BOOL added = NO;
    NSInteger count = self.uiSpaces.count;
    for (NSInteger i = 0; i < count; i++) {
        ShareExtensionSpace *lUISpace = self.uiSpaces[i];
        if ([lUISpace.nameSpace caseInsensitiveCompare:uiSpace.nameSpace] == NSOrderedDescending) {
            [self.uiSpaces insertObject:uiSpace atIndex:i];
            added = YES;
            break;
        }
    }
    
    if (self.currentSpace && [self.currentSpace.uuid isEqual:space.uuid]) {
        uiSpace.isCurrentSpace = YES;
    } else {
        uiSpace.isCurrentSpace = NO;
    }
    
    if (!added) {
        [self.uiSpaces addObject:uiSpace];
    }
}

- (void)reloadContactTableData {
    DDLogVerbose(@"%@ reloadContactTableData", LOG_TAG);
    
    self.refreshTableScheduled = NO;
    [self.tableView reloadData];
}

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);
    
    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadContactTableData];
        });
    }
}

#pragma mark - UISearchBarDelegate

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    DDLogVerbose(@"%@ searchBar: %@ textDidChange: %@", LOG_TAG, searchBar, searchText);
    
    [self.uiContacts removeAllObjects];
    [self.uiGroups removeAllObjects];
    [self refreshTable];
    
    if (![searchText isEqualToString:@""]) {
        [self.shareService findContactsAndGroupsByName:searchText];
    } else {
        [self.shareService getContactsAndGroups];
    }
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    DDLogVerbose(@"%@ searchBarCancelButtonClicked: %@", LOG_TAG, searchBar);
    
    [self.shareService getContactsAndGroups];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return SHARE_VIEW_SECTION_COUNT;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CONTACTS_VIEW_SECTION) {
        return self.uiContacts.count;
    } else if (section == GROUPS_VIEW_SECTION) {
        return self.uiGroups.count;
    }
    return 0;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    switch (section) {
        case CONTACTS_VIEW_SECTION:
            if (self.uiContacts.count > 0) {
                return DESIGN_SECTION_HEIGHT * DesignExtension.HEIGHT_RATIO;
            }
            break;
            
        case GROUPS_VIEW_SECTION:
            if (self.uiGroups.count > 0) {
                return DESIGN_SECTION_HEIGHT * DesignExtension.HEIGHT_RATIO;
            }
            break;
            
        default:
            break;
    }
    
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    
    return DesignExtension.HEIGHT_RATIO * DESIGN_CELL_HEIGHT;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    ShareExtensionHeaderView *shareExtensionHeaderView = [tableView dequeueReusableHeaderFooterViewWithIdentifier:SHARE_EXTENSION_HEADER_VIEW_IDENTIFIER];
    if (!shareExtensionHeaderView) {
        shareExtensionHeaderView = [[ShareExtensionHeaderView alloc] initWithReuseIdentifier:SHARE_EXTENSION_HEADER_VIEW_IDENTIFIER];
    }
    
    NSString *sectionName = @"";
    switch (section) {
        case CONTACTS_VIEW_SECTION: {
            if (self.uiContacts.count > 0)
                sectionName = TwinmeLocalizedString(@"share_view_contact_list", nil);
        }
            break;
            
        case GROUPS_VIEW_SECTION:
            if (self.uiGroups.count > 0) {
                sectionName = TwinmeLocalizedString(@"share_view_group_list", nil);
            }
            break;
            
        default:
            break;
    }
    
    [shareExtensionHeaderView bindWithTitle:sectionName];
    
    return shareExtensionHeaderView;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    ShareExtensionContactCell *shareExtensionCell = (ShareExtensionContactCell *)[tableView dequeueReusableCellWithIdentifier:SHARE_EXTENSION_CONTACT_CELL_IDENTIFIER];
    if (!shareExtensionCell) {
        shareExtensionCell = [[ShareExtensionContactCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SHARE_EXTENSION_CONTACT_CELL_IDENTIFIER];
    }
    
    if (indexPath.section == CONTACTS_VIEW_SECTION) {
        if (indexPath.row < self.uiContacts.count) {
            UIContact *uiContact = [self.uiContacts objectAtIndex:indexPath.row];
            BOOL hideSeparator = indexPath.row + 1 == self.uiContacts.count ? YES : NO;
            
            if ([self isSelectedContact:uiContact]) {
                [shareExtensionCell setChecked:YES];
            } else {
                [shareExtensionCell setChecked:NO];
            }
            
            [shareExtensionCell bindWithName:uiContact.name avatar:uiContact.avatar isCertified:uiContact.isCertified hideSeparator:hideSeparator];
        }
    } else {
        if (indexPath.row < self.uiGroups.count) {
            UIContact *uiGroup = [self.uiGroups objectAtIndex:indexPath.row];
            BOOL hideSeparator = indexPath.row + 1 == self.uiGroups.count ? YES : NO;
            
            if ([self isSelectedContact:uiGroup]) {
                [shareExtensionCell setChecked:YES];
            } else {
                [shareExtensionCell setChecked:NO];
            }
            
            [shareExtensionCell bindWithName:uiGroup.name avatar:uiGroup.avatar isCertified:NO hideSeparator:hideSeparator];
        }
    }
    
    
    return shareExtensionCell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
        
    if (self.sending) {
        return;
    }
    
    UIContact *contact;
    if (indexPath.section == CONTACTS_VIEW_SECTION) {
        if (indexPath.row >= self.uiContacts.count) {
            return;
        }
        contact = [self.uiContacts objectAtIndex:indexPath.row];
    } else if (indexPath.section == GROUPS_VIEW_SECTION) {
        if (indexPath.row >= self.uiGroups.count) {
            return;
        }
        contact = [self.uiGroups objectAtIndex:indexPath.row];
    }
    
    if (!contact) {
        return;
    }
    
    ShareExtensionContactCell *shareExtensionContactCell = [self.tableView cellForRowAtIndexPath:indexPath];
    NSInteger indexContact = [self indexForContact:contact];
    if (indexContact != -1) {
        [self.uiSelectedContact removeObjectAtIndex:indexContact];
        [shareExtensionContactCell setChecked:NO];
    } else {
        [self.uiSelectedContact addObject:contact];
        [shareExtensionContactCell setChecked:YES];
    }

    [self.selectedCollectionView reloadData];
    self.bottomView.hidden = self.uiSelectedContact.count == 0;
    [self updateBottomHeight];
    if (indexContact == -1) {
        NSIndexPath *insertedIndexPath = [NSIndexPath indexPathForItem:self.uiSelectedContact.count - 1 inSection:0];
        [self.selectedCollectionView layoutIfNeeded];
        [self.selectedCollectionView scrollToItemAtIndexPath:insertedIndexPath atScrollPosition:UICollectionViewScrollPositionRight animated:YES];
    }
    [self.tableView reloadData];
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    return self.uiSelectedContact.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);
    
    CGFloat heightCell = DESIGN_COLLECTION_CELL_HEIGHT * DesignExtension.HEIGHT_RATIO;
    return CGSizeMake(heightCell, heightCell);
}

- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout minimumLineSpacingForSectionAtIndex:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ minimumLineSpacingForSectionAtIndex: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return 0;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(nonnull UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ referenceSizeForHeaderInSection: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGSizeMake(0, 0);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(nonnull NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ cellForItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);
    
    ShareExtensionSelectedCell *shareExtensionSelectedCell = [collectionView dequeueReusableCellWithReuseIdentifier:SHARE_EXTENSION_SELECTED_CELL_IDENTIFIER forIndexPath:indexPath];
    
    if (indexPath.row >= self.uiSelectedContact.count) {
        [shareExtensionSelectedCell bindWithAvatar:nil];
        return shareExtensionSelectedCell;
    }

    UIContact *uiContact = self.uiSelectedContact[indexPath.row];
    UIImage *avatar = uiContact.avatar;
    [shareExtensionSelectedCell bindWithAvatar:avatar];

    return shareExtensionSelectedCell;
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    CGFloat customRightViewWidth = DESIGN_RIGHT_BUTTON_WIDTH * DesignExtension.WIDTH_RATIO;
    UIView *customRightView = [[UIView alloc]initWithFrame:CGRectMake(0, 0, customRightViewWidth, DESIGN_RIGHT_BUTTON_HEIGHT)];
    customRightView.userInteractionEnabled = YES;
    UITapGestureRecognizer *avatarGestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSpaceTapGesture:)];
    [customRightView addGestureRecognizer:avatarGestureRecognizer];
    customRightView.isAccessibilityElement = YES;
    
    self.avatarImageView = [[UIImageView alloc]initWithFrame:CGRectMake(0, 0, DESIGN_AVATAR_HEIGHT, DESIGN_AVATAR_HEIGHT)];
    self.avatarImageView.clipsToBounds = YES;
    self.avatarImageView.userInteractionEnabled = YES;
    self.avatarImageView.layer.cornerRadius = DesignExtension.SPACE_RADIUS_RATIO * DESIGN_AVATAR_HEIGHT;
    [customRightView addSubview:self.avatarImageView];
    self.avatarImageView.center = CGPointMake(customRightView.frame.size.width * 0.5, customRightView.frame.size.height * 0.5);
    
    self.avatarLabel = [[UILabel alloc]initWithFrame:CGRectMake(0, 0, DESIGN_AVATAR_HEIGHT, DESIGN_AVATAR_HEIGHT)];
    self.avatarLabel.textColor = [UIColor whiteColor];
    self.avatarLabel.font = DesignExtension.FONT_BOLD36;
    self.avatarLabel.textAlignment = NSTextAlignmentCenter;
    [customRightView addSubview:self.avatarLabel];
    self.avatarLabel.center = CGPointMake(customRightView.frame.size.width * 0.5, customRightView.frame.size.height * 0.5);
        
    UIBarButtonItem *rightBarButtonItem = [[UIBarButtonItem alloc]initWithCustomView:customRightView];
    self.navigationItem.rightBarButtonItem = rightBarButtonItem;
    
    UIColor *backgroundColor = DesignExtension.NAVIGATION_BACKGROUND_COLOR;
    
    UINavigationBarAppearance *navBarAppearance = [self.navigationController.navigationBar standardAppearance];
    [navBarAppearance configureWithOpaqueBackground];
    navBarAppearance.titleTextAttributes = @{NSFontAttributeName: DesignExtension.FONT_BOLD34, NSForegroundColorAttributeName: [UIColor whiteColor]};
    navBarAppearance.largeTitleTextAttributes = @{NSFontAttributeName: DesignExtension.FONT_BOLD68, NSForegroundColorAttributeName: [UIColor whiteColor]};
    navBarAppearance.backgroundColor = backgroundColor;
    self.navigationController.navigationBar.standardAppearance = navBarAppearance;
    self.navigationController.navigationBar.scrollEdgeAppearance = navBarAppearance;
    self.navigationController.navigationBar.compactAppearance = navBarAppearance;
    self.navigationController.navigationBar.tintColor = [UIColor whiteColor];
    
    self.navigationItem.title = TwinmeLocalizedString(@"application_name", nil).capitalizedString;
    
    self.view.backgroundColor = [UIColor whiteColor];
    
    self.cancelBarButtonItem = [[UIBarButtonItem alloc]initWithTitle:TwinmeLocalizedString(@"application_cancel", nil) style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelTapGesture:)];
    [self.cancelBarButtonItem setTitleTextAttributes: @{NSFontAttributeName: DesignExtension.FONT_REGULAR34, NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateNormal];
    [self.cancelBarButtonItem setTitleTextAttributes: @{NSFontAttributeName: DesignExtension.FONT_REGULAR34, NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.5]} forState:UIControlStateDisabled];
    self.navigationItem.leftBarButtonItem = self.cancelBarButtonItem;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    
    self.searchController = [[UISearchController alloc]initWithSearchResultsController:nil];
    self.searchController.searchBar.placeholder = TwinmeLocalizedString(@"application_search_hint", nil);
    
    UISearchBar *contactSearchBar = self.searchController.searchBar;
    contactSearchBar.barStyle = UIBarStyleDefault;
    contactSearchBar.searchBarStyle = UISearchBarStyleProminent;
    contactSearchBar.translucent = NO;
    contactSearchBar.barTintColor = DesignExtension.NAVIGATION_BACKGROUND_COLOR;
    contactSearchBar.tintColor = [UIColor whiteColor];
    contactSearchBar.placeholder = TwinmeLocalizedString(@"application_search_hint", nil);
    contactSearchBar.backgroundImage = [UIImage new];
    contactSearchBar.backgroundColor = DesignExtension.NAVIGATION_BACKGROUND_COLOR;
    contactSearchBar.delegate = self;
    
    self.searchController.searchBar.backgroundColor = [UIColor whiteColor];
    self.searchController.searchBar.searchTextField.backgroundColor = DesignExtension.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.searchController.searchBar.searchTextField.tintColor = DesignExtension.FONT_COLOR_DEFAULT;
    self.searchController.searchBar.searchTextField.textColor = DesignExtension.FONT_COLOR_DEFAULT;
    self.searchController.searchBar.translucent = NO;
    self.navigationItem.searchController = self.searchController;
    
    self.tableView.backgroundColor = DesignExtension.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.tableFooterView = nil;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.sectionHeaderHeight = 0;
    self.tableView.sectionFooterHeight = 0;
    
    [self.tableView registerNib:[UINib nibWithNibName:@"ShareExtensionContactCell" bundle:nil] forCellReuseIdentifier:SHARE_EXTENSION_CONTACT_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"ShareExtensionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:SHARE_EXTENSION_HEADER_VIEW_IDENTIFIER];
    
    self.selectedCollectionViewTopConstraint.constant *= DesignExtension.HEIGHT_RATIO;
    self.selectedCollectionViewHeightConstraint.constant = DESIGN_COLLECTION_CELL_HEIGHT * DesignExtension.HEIGHT_RATIO;
    
    UICollectionViewFlowLayout* viewFlowLayout = [[UICollectionViewFlowLayout alloc] init];
    [viewFlowLayout setScrollDirection:UICollectionViewScrollDirectionHorizontal];
    [viewFlowLayout setMinimumInteritemSpacing:0];
    [viewFlowLayout setMinimumLineSpacing:0];
    CGFloat heightCell = DESIGN_COLLECTION_CELL_HEIGHT * DesignExtension.HEIGHT_RATIO;
    [viewFlowLayout setItemSize:CGSizeMake(heightCell, heightCell)];
    
    [self.selectedCollectionView setCollectionViewLayout:viewFlowLayout];
    self.selectedCollectionView.dataSource = self;
    self.selectedCollectionView.backgroundColor = DesignExtension.WHITE_COLOR;
    [self.selectedCollectionView registerNib:[UINib nibWithNibName:@"ShareExtensionSelectedCell" bundle:nil] forCellWithReuseIdentifier:SHARE_EXTENSION_SELECTED_CELL_IDENTIFIER];
    
    self.separatorViewHeightConstraint.constant = DesignExtension.SEPARATOR_HEIGHT;
    self.separatorView.backgroundColor = DesignExtension.SEPARATOR_COLOR_GREY;
    
    self.bottomViewBottomConstraint.constant = 0;
    [self updateBottomHeight];

    self.bottomView.backgroundColor = DesignExtension.WHITE_COLOR;
    self.bottomView.hidden = YES;

    self.sendViewLeadingConstraint.constant *= DesignExtension.WIDTH_RATIO;
    self.sendViewTrailingConstraint.constant *= DesignExtension.WIDTH_RATIO;
    self.sendViewHeightConstraint.constant *= DesignExtension.HEIGHT_RATIO;
    
    self.sendView.backgroundColor = DesignExtension.DEFAULT_COLOR;
    self.sendView.clipsToBounds = YES;
    self.sendView.layer.cornerRadius =  self.sendViewHeightConstraint.constant * 0.5f;
    self.sendView.accessibilityLabel = TwinmeLocalizedString(@"feedback_view_send", nil);
    self.sendView.isAccessibilityElement = YES;
    [self.sendView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSendTapGesture:)]];
    
    self.sendImageViewHeightConstraint.constant *= DesignExtension.HEIGHT_RATIO;
    
    self.sendImageView.image =  [self.sendImageView.image imageFlippedForRightToLeftLayoutDirection];
    
    self.activityIndicatorView = [[UIActivityIndicatorView alloc]initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.activityIndicatorView.center = self.view.center;
    [self.activityIndicatorView hidesWhenStopped];
    
    [self.view addSubview:self.activityIndicatorView];
}

- (void)setupDirectory {
    DDLogVerbose(@"%@ setupDirectory", LOG_TAG);
    
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSURL *groupURL = [fileManager containerURLForSecurityApplicationGroupIdentifier:[TLTwinlife APP_GROUP_NAME]];
    self.previewPath = [groupURL URLByAppendingPathComponent:@"preview" isDirectory:YES].path;
        
    [fileManager removeItemAtPath:self.previewPath error:nil];

    [fileManager createDirectoryAtPath:self.previewPath
           withIntermediateDirectories:YES
                            attributes:nil
                                 error:nil];
}

- (void)handleCancelTapGesture:(UIButton *)sender {
    DDLogVerbose(@"%@ handlecancelTapGesture: %@", LOG_TAG, sender);

    self.finishWithAction = YES;
    [self.uiContacts removeAllObjects];
    [self.uiGroups removeAllObjects];
    [self refreshTable];
    self.contact = nil;

    // Stop the twinlife framework and acknowledge the shared content only when we are ready to suspend.
    [self.shareService stopWithCompletionHandler:^(TLBaseServiceErrorCode errorCode) {
        NSError *error = [[NSError alloc]initWithDomain:[[NSBundle mainBundle] bundleIdentifier] code:0 userInfo:nil];
        [self.extensionContext cancelRequestWithError:error];
    }];
}

- (void)handleSpaceTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSpaceTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        self.startSelectSpace = YES;
        ShareExtensionSpaceViewController *spacesViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"SelectSpaceViewController"];
        spacesViewController.shareExtensionSpaceDelegate = self;
        [spacesViewController initWithSpaces:self.uiSpaces];
        [self.navigationController pushViewController:spacesViewController animated:YES];
    }
}

- (void)handleSendTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSendTapGesture: %@", LOG_TAG, sender);

    // Ignore a second tap while the shared items are loaded and sent.
    if (self.sending) {
        return;
    }
    self.pendingShareContacts = [self.uiSelectedContact mutableCopy];
    self.sending = YES;
    self.sendView.userInteractionEnabled = NO;
    self.cancelBarButtonItem.enabled = NO;

    [self.activityIndicatorView startAnimating];
    
    [self loadItem];
}

- (void)loadItem {
    DDLogVerbose(@"%@ loadItem", LOG_TAG);
    
    NSExtensionItem *item = self.extensionContext.inputItems.firstObject;
    if (self.currentItem >= item.attachments.count) {
        [self shareContent];
        return;
    }

    NSItemProvider *itemProvider = [item.attachments objectAtIndex:self.currentItem];
    if ([itemProvider hasItemConformingToTypeIdentifier:UTTypeFileURL.identifier]) {
        [self loadFileWithItemProvider:itemProvider typeIdentifier:UTTypeFileURL.identifier];
    } else if ([itemProvider hasItemConformingToTypeIdentifier:UTTypeImage.identifier]) {
        [self loadImageWithItemProvider:itemProvider];
    } else if ([itemProvider hasItemConformingToTypeIdentifier:UTTypeMovie.identifier]) {
        [self loadFileWithItemProvider:itemProvider typeIdentifier:UTTypeMovie.identifier];
    } else if ([itemProvider hasItemConformingToTypeIdentifier:UTTypeURL.identifier]) {
        [self loadURLWithItemProvider:itemProvider];
    } else if ([itemProvider hasItemConformingToTypeIdentifier:UTTypeText.identifier]) {
        [self loadTextWithItemProvider:itemProvider];
    } else {
        // Unsupported item: skip it so that the other items are still shared.
        DDLogWarn(@"%@ loadItem: unsupported item types %@", LOG_TAG, itemProvider.registeredTypeIdentifiers);
        [self didLoadItemWithContent:nil];
    }
}

/// A shared item was loaded (content is nil when it failed): record it and proceed with the next item.
/// The item provider completion handlers are called from arbitrary threads, continue from the main thread
/// because `contents` and `currentItem` are only used from the main thread.
- (void)didLoadItemWithContent:(nullable id)content {
    DDLogVerbose(@"%@ didLoadItemWithContent: %@", LOG_TAG, content);

    dispatch_async(dispatch_get_main_queue(), ^{
        if (content) {
            [self.contents addObject:content];
        }
        self.currentItem++;
        [self loadItem];
    });
}

- (nonnull NSURL *)previewURLWithExtension:(nonnull NSString *)extension {
    DDLogVerbose(@"%@ previewURLWithExtension: %@", LOG_TAG, extension);

    NSString *fileName = [NSString stringWithFormat:@"%@.%@", [[NSProcessInfo processInfo] globallyUniqueString], extension];
    return [NSURL fileURLWithPath:[self.previewPath stringByAppendingPathComponent:fileName]];
}

- (void)loadImageWithItemProvider:(nonnull NSItemProvider *)itemProvider {
    DDLogVerbose(@"%@ loadImageWithItemProvider: %@", LOG_TAG, itemProvider);

    NSString *typeIdentifier = UTTypeImage.identifier;
    [itemProvider loadDataRepresentationForTypeIdentifier:typeIdentifier completionHandler:^(NSData * _Nullable data, NSError * _Nullable error) {
        if (!error && data && [UIImage imageWithData:data]) {
            // Keep the image data as is (an animated GIF must not be re-encoded), only guess the extension.
            NSString *extension = @"jpg";
            CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)data, nil);
            if (source) {
                if (CGImageSourceGetCount(source) > 1) {
                    extension = @"gif";
                }
                CFRelease(source);
            }

            NSURL *url = [self previewURLWithExtension:extension];
            [self didLoadItemWithContent:[data writeToURL:url options:NSDataWritingAtomic error:nil] ? url : nil];
            return;
        }

        // The data representation is not available: ask for the item which is either an image or a file URL.
        [itemProvider loadItemForTypeIdentifier:typeIdentifier options:nil completionHandler:^(id<NSSecureCoding> lItem, NSError *lError) {
            UIImage *image = nil;
            if (lError) {
                DDLogWarn(@"%@ loadImageWithItemProvider: %@", LOG_TAG, lError);
            } else if ([(NSObject *)lItem isKindOfClass:[UIImage class]]) {
                image = (UIImage *)lItem;
            } else if ([(NSObject *)lItem isKindOfClass:[NSURL class]]) {
                image = [UIImage imageWithData:[NSData dataWithContentsOfURL:(NSURL *)lItem]];
            }

            NSURL *url = nil;
            if (image) {
                url = [self previewURLWithExtension:@"jpg"];
                if (![UIImageJPEGRepresentation(image, 1.0) writeToURL:url options:NSDataWritingAtomic error:nil]) {
                    url = nil;
                }
            }
            [self didLoadItemWithContent:url];
        }];
    }];
}

- (void)loadFileWithItemProvider:(nonnull NSItemProvider *)itemProvider typeIdentifier:(nonnull NSString *)typeIdentifier {
    DDLogVerbose(@"%@ loadFileWithItemProvider: %@ typeIdentifier: %@", LOG_TAG, itemProvider, typeIdentifier);

    [itemProvider loadItemForTypeIdentifier:typeIdentifier options:nil completionHandler:^(NSURL *url, NSError *error) {
        if (error || ![url isKindOfClass:[NSURL class]] || !url.isFileURL) {
            DDLogWarn(@"%@ loadFileWithItemProvider: %@ error: %@", LOG_TAG, url, error);
            [self didLoadItemWithContent:nil];
            return;
        }

        // The file can be large: copy it from a background queue to keep the UI responsive.
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            [self didLoadItemWithContent:[self copyFileToPreviewWithURL:url]];
        });
    }];
}

/// Copy the shared file in the preview directory of the app group and return the copy or nil if it failed.
- (nullable NSURL *)copyFileToPreviewWithURL:(nonnull NSURL *)url {
    DDLogVerbose(@"%@ copyFileToPreviewWithURL: %@", LOG_TAG, url);

    NSString *fileName = url.lastPathComponent;
    if (fileName.length == 0) {
        return nil;
    }

    NSError *error = nil;
    NSFileHandle *readFileHandle = [NSFileHandle fileHandleForReadingFromURL:url error:&error];
    if (!readFileHandle) {
        DDLogWarn(@"%@ copyFileToPreviewWithURL: cannot read %@: %@", LOG_TAG, url, error);
        return nil;
    }

    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSURL *fileURL = [NSURL fileURLWithPath:[self.previewPath stringByAppendingPathComponent:fileName]];
    NSFileHandle *fileHandle = nil;
    if ([fileManager createFileAtPath:fileURL.path contents:nil attributes:nil]) {
        fileHandle = [NSFileHandle fileHandleForWritingAtPath:fileURL.path];
    }
    if (!fileHandle) {
        DDLogWarn(@"%@ copyFileToPreviewWithURL: cannot create %@", LOG_TAG, fileURL);
        [readFileHandle closeFile];
        return nil;
    }

    unsigned long long totalSize = 0;
    BOOL success = YES;
    while (success) {
        @autoreleasepool {
            NSData *data = [readFileHandle readDataUpToLength:DATA_CHUNK_SIZE error:&error];
            if (!data) {
                DDLogWarn(@"%@ copyFileToPreviewWithURL: read error %@", LOG_TAG, error);
                success = NO;
            } else if (data.length == 0) {
                break;
            } else if (![fileHandle writeData:data error:&error]) {
                DDLogWarn(@"%@ copyFileToPreviewWithURL: write error %@", LOG_TAG, error);
                success = NO;
            } else {
                totalSize += data.length;
            }
        }
    }
    [fileHandle closeFile];
    [readFileHandle closeFile];

    if (!success || totalSize == 0) {
        [fileManager removeItemAtURL:fileURL error:nil];
        return nil;
    }
    return fileURL;
}

- (void)loadURLWithItemProvider:(nonnull NSItemProvider *)itemProvider {
    DDLogVerbose(@"%@ loadURLWithItemProvider: %@", LOG_TAG, itemProvider);

    [itemProvider loadItemForTypeIdentifier:UTTypeURL.identifier options:nil completionHandler:^(NSURL *url, NSError *error) {
        if (error || ![url isKindOfClass:[NSURL class]]) {
            DDLogWarn(@"%@ loadURLWithItemProvider: %@ error: %@", LOG_TAG, url, error);
            [self didLoadItemWithContent:nil];
            return;
        }
        [self didLoadItemWithContent:url.absoluteString];
    }];
}

- (void)loadTextWithItemProvider:(nonnull NSItemProvider *)itemProvider {
    DDLogVerbose(@"%@ loadTextWithItemProvider: %@", LOG_TAG, itemProvider);

    [itemProvider loadItemForTypeIdentifier:UTTypeText.identifier options:nil completionHandler:^(NSString *content, NSError *error) {
        if (error || ![content isKindOfClass:[NSString class]] || content.length == 0) {
            DDLogWarn(@"%@ loadTextWithItemProvider: %@ error: %@", LOG_TAG, content, error);
            [self didLoadItemWithContent:nil];
            return;
        }
        [self didLoadItemWithContent:content];
    }];
}

- (void)shareContent {
    DDLogVerbose(@"%@ shareContent", LOG_TAG);

    if (self.contents.count == 0) {
        // Every shared item failed to load: there is nothing to share.
        DDLogWarn(@"%@ shareContent: no content was loaded, cancel the share", LOG_TAG);
        [self.activityIndicatorView stopAnimating];
        [self handleCancelTapGesture:nil];
        return;
    }
        
    if (self.pendingShareContacts.count == 0) {
        DDLogWarn(@"%@ shareContent: no contact was selected, cancel the share", LOG_TAG);
        [self.activityIndicatorView stopAnimating];
        [self handleCancelTapGesture:nil];
        return;
    }

    [self initShareURL];

    UIContact *selectedContact = [self.pendingShareContacts objectAtIndex:0];
    [self.pendingShareContacts removeObjectAtIndex:0];
    
    TLSpaceSettings *spaceSettings = selectedContact.contact.space.settings;
    if ([selectedContact.contact.space.settings getBooleanWithName:PROPERTY_DEFAULT_MESSAGE_SETTINGS defaultValue:YES]) {
        spaceSettings = [self.shareService getDefaultSpaceSettings];
    }
    
    self.messageCopyAllowed = spaceSettings.messageCopyAllowed;
    self.contact = selectedContact.contact;
    
    if (selectedContact.contact.isGroup) {
        [self.shareService getConversationWithGroup:(TLGroup *)selectedContact.contact];
    } else {
        [self.shareService getConversationWithContact:(TLContact *)selectedContact.contact];
    }
}

- (void)updateSpace {
    DDLogVerbose(@"%@ updateSpace", LOG_TAG);
    
    if (!self.currentSpace) {
        return;
    }
            
    if (self.currentSpace.avatarId) {
        self.avatarLabel.hidden = YES;
        [self.shareService getImageWithSpace:self.currentSpace withBlock:^(UIImage *image) {
            self.avatarImageView.image = image;
        }];
    } else {
        self.avatarImageView.image = nil;
        self.avatarLabel.hidden = NO;
        if (self.currentSpace.settings.style) {
            self.avatarImageView.backgroundColor = [DesignExtension colorWithHexString:self.currentSpace.settings.style alpha:1.0];
        } else {
            self.avatarImageView.backgroundColor = DesignExtension.MAIN_COLOR;
        }
        
        self.avatarLabel.text = [NSString firstCharacter:self.currentSpace.settings.name];
    }
}

- (BOOL)showLockScreen {
    DDLogVerbose(@"%@ showLockScreen", LOG_TAG);
    
    BOOL screenLock = NO;
    
    NSUserDefaults *userDefaults = [TLTwinlife getAppSharedUserDefaults];
    id object = [userDefaults objectForKey:SCREEN_LOCK];
    if (object) {
        screenLock = [object boolValue];
    }
    
    return screenLock;
}
    
- (BOOL)isSelectedContact:(UIContact *)contact {
    DDLogVerbose(@"%@ isSelectedContact: %@", LOG_TAG, contact);

    for (UIContact *uiContact in self.uiSelectedContact) {
        if ([contact.contact.uuid isEqual:uiContact.contact.uuid]) {
            return YES;
        }
    }
    return NO;
}
 
- (void)initShareURL {
    DDLogVerbose(@"%@ initShareURL", LOG_TAG);
    
    NSMutableArray *selectedOriginators = [[NSMutableArray alloc]init];
    for (UIContact *contact in self.uiSelectedContact) {
        [selectedOriginators addObject:contact.contact];
    }
    
    BOOL fileToSend = NO;
    if (self.contents.count > 0) {
        for (id object in self.contents) {
            if ([object isKindOfClass:[NSURL class]]) {
                fileToSend = YES;
                break;
            }
        }
    }
    
    self.shareURL = [self.shareService getConversationURLWithOriginators:selectedOriginators startPreviewFile:fileToSend];
}

- (NSInteger)indexForContact:(UIContact *)contact {
    DDLogVerbose(@"%@ indexForContact: %@", LOG_TAG, contact);

    int index = -1;
    for (UIContact *uiContact in self.uiSelectedContact) {
        index++;
        if ([contact.contact.uuid isEqual:uiContact.contact.uuid]) {
            return index;
        }
    }
    return -1;
}

- (CGFloat)safeAreaBottomInset {
    DDLogVerbose(@"%@ safeAreaBottomInset", LOG_TAG);
    
    UIWindow *window = self.view.window;
    if (window) {
        return window.safeAreaInsets.bottom;
    }
    
    return self.view.safeAreaInsets.bottom;
}

- (void)updateBottomHeight {
    DDLogVerbose(@"%@ updateBottomHeight", LOG_TAG);
    
    CGFloat selectedContactsHeight = self.selectedCollectionViewTopConstraint.constant + self.selectedCollectionViewHeightConstraint.constant + (self.keyboardHidden ? [self safeAreaBottomInset] : 0);
    CGFloat bottomViewHeight = MAX(selectedContactsHeight, self.sendViewHeightConstraint.constant);
    
    self.bottomViewHeightConstraint.constant = bottomViewHeight;
    self.bottomView.hidden = self.uiSelectedContact.count == 0;
    self.tableViewBottomConstraint.constant = self.bottomView.hidden ? 0 : bottomViewHeight + self.bottomViewBottomConstraint.constant;
}


@end
