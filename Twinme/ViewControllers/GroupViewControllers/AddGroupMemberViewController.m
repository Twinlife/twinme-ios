/*
 *  Copyright (c) 2018-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLConversationService.h>

#import <Twinme/TLTwinmeAttributes.h>
#import <Twinme/TLProfile.h>
#import <Twinme/TLOriginator.h>
#import <Twinme/TLContact.h>
#import <Twinme/TLGroup.h>
#import <Twinme/TLGroupMember.h>
#import <Twinme/UIImage+Resize.h>

#import <Utils/NSString+Utils.h>

#import "AddGroupMemberViewController.h"
#import <TwinmeCommon/GroupService.h>

#import "AddGroupMemberCell.h"
#import "SelectedGroupMemberCell.h"

#import <TwinmeCommon/UIContact.h>
#import <TwinmeCommon/AlertMessageView.h>

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *ADD_GROUP_MEMBER_CELL_IDENTIFIER = @"AddGroupMemberCellIdentifier";
static NSString *SELECTED_GROUP_MEMBER_CELL_IDENTIFIER = @"SelectedGroupMemberCellIdentifier";

static CGFloat DESIGN_COLLECTION_CELL_HEIGHT = 116;

static NSInteger LIMIT_ALERT_VIEW_TAG = 1;

@interface AddGroupMemberViewController () <GroupServiceDelegate, UITableViewDelegate, UITableViewDataSource, UICollectionViewDataSource, UITextFieldDelegate, UISearchBarDelegate, AlertMessageViewDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *separatorView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *bottomViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *bottomViewBottomConstraint;
@property (weak, nonatomic) IBOutlet UIView *bottomView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *selectedCollectionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *selectedCollectionViewTopConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *selectedCollectionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *addView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *addLabel;

@property (nonatomic) UILabel *titleLabel;
@property (nonatomic) UIBarButtonItem *cancelBarButtonItem;
@property (nonatomic) UISearchController *searchController;

@property (nonatomic) NSMutableArray *uiContacts;
@property (nonatomic) NSMutableArray *uiMembers;
@property (nonatomic) NSMutableArray *uiInvitedMembers;
@property (nonatomic) NSMutableArray *contactInvitations;
@property (nonatomic) TLGroup *group;
@property (nonatomic) id<TLGroupConversation> groupConversation;
@property (nonatomic) NSMutableDictionary<NSUUID *, TLInvitationDescriptor *> *pendingInvitations;

@property (nonatomic) GroupService *groupService;
@property (nonatomic) BOOL needRefresh;
@property (nonatomic) BOOL refreshTableScheduled;
@property (nonatomic) BOOL keyboardHidden;
@property (nonatomic) BOOL fromCreateGroup;
@property (nonatomic) UIImage *adminAvatar;

@end

//
// Implementation: AddGroupMemberViewController
//

#undef LOG_TAG
#define LOG_TAG @"AddGroupMemberViewController"

@implementation AddGroupMemberViewController

#pragma mark - UIViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _uiContacts = [[NSMutableArray alloc] init];
        _uiMembers = [[NSMutableArray alloc] init];
        _uiInvitedMembers = [[NSMutableArray alloc] init];
        _contactInvitations = [[NSMutableArray alloc] init];
        _needRefresh = NO;
        _keyboardHidden = YES;
        _fromCreateGroup = NO;
        
        _groupService = [[GroupService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
    [self.groupService getContacts];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %d", LOG_TAG, animated);
    
    [super viewWillAppear:animated];
    
    if (self.needRefresh) {
        self.needRefresh = NO;
        [self.groupService getContacts];
    }
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %d", LOG_TAG, animated);
    
    self.needRefresh = YES;
    [super viewWillDisappear:animated];
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)keyboardWillShow:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillShow: %@", LOG_TAG, notification);
    
    if (!self.keyboardHidden) {
        return;
    }
    
    self.keyboardHidden = NO;
    NSDictionary *info = [notification userInfo];
    CGSize keyboardSize = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size;
    CGFloat value = self.view.frame.size.height - [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y;
    self.bottomViewBottomConstraint.constant = value;
    [self updateBottomHeight];
    
    if ([self.twinmeApplication getDefaultKeyboardHeight] != keyboardSize.height) {
        [self.twinmeApplication setDefaultKeyboardHeight:keyboardSize.height];
    }
}

- (void)keyboardWillHide:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillHide: %@", LOG_TAG, notification);
    
    self.keyboardHidden = YES;
    
    UIWindow *window = [self currentWindow];
    CGFloat safeAreaInset;
    if (window) {
        safeAreaInset = window.safeAreaInsets.bottom;
    } else {
        safeAreaInset = self.view.safeAreaInsets.bottom;
    }
    
    self.bottomViewBottomConstraint.constant  = 0;
    [self updateBottomHeight];
}

- (void)keyboardWillChangeFrame:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillChangeFrame: %@", LOG_TAG, notification);
    
    NSDictionary *info = [notification userInfo];
    CGFloat bottomViewHeight = self.uiMembers.count > 0 ? self.bottomViewHeightConstraint.constant + self.bottomViewBottomConstraint.constant : 0;
    self.tableViewBottomConstraint.constant = self.view.frame.size.height - [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y - bottomViewHeight;
}

#pragma mark - Public methods

- (void)initWithMembers:(NSMutableArray *)members fromCreateGroup:(BOOL)fromCreateGroup {
    DDLogVerbose(@"%@ initWithMembers: %@ fromCreateGroup: %@", LOG_TAG, members, fromCreateGroup ? @"YES":@"NO");
    
    self.fromCreateGroup = fromCreateGroup;
    
    if (self.fromCreateGroup) {
        [self.groupService getImageWithProfile:self.defaultProfile withBlock:^(UIImage *image) {
            self.adminAvatar = image;
        }];
    }
    
    self.uiMembers = [members mutableCopy];
}

- (void)initWithGroup:(TLGroup *)group {
    DDLogVerbose(@"%@ initWithGroup: %@", LOG_TAG, group);
    
    self.group = group;
    [self.groupService initWithGroup:group];
    [self.groupService getGroupWithGroupId:group.uuid];
}

#pragma mark - GroupServiceDelegate

- (void)onSetCurrentSpace:(nonnull TLSpace *)space {
    DDLogVerbose(@"%@ onSetCurrentSpace: %@", LOG_TAG, space);

}

- (void)onGetGroup:(nonnull TLGroup *)group groupMembers:(nonnull NSArray<TLGroupMember *> *)groupMembers conversation:(nonnull id<TLGroupConversation>)conversation {
    DDLogVerbose(@"%@ onGetGroup: %@ groupMembers: %@ conversation:%@", LOG_TAG, group, groupMembers, conversation);
    
    self.group = group;
    self.groupConversation = conversation;
    
    [self.uiInvitedMembers removeAllObjects];
    
    self.refreshTableScheduled = YES;
    for (TLGroupMember *member in groupMembers) {
        [self updateUIContactWithGroupMember:member avatar:nil];
    }
    
    self.refreshTableScheduled = NO;
    [self.tableView reloadData];
}

- (void)onListPendingInvitations:(nonnull NSMutableDictionary<NSUUID *, TLInvitationDescriptor *> *)list {
    DDLogVerbose(@"%@ onListPendingInvitations: %@", LOG_TAG, list);

    self.pendingInvitations = list;
    
    for (NSUUID *uuid in self.pendingInvitations.allKeys) {
        for (UIContact *uiContact in self.uiContacts) {
            if ([uiContact.contact.uuid isEqual:uuid]) {
                [self.uiMembers addObject:uiContact];
                break;
            }
        }
    }
}

- (void)onInviteGroup:(id<TLConversation>)conversation invitation:(TLInvitationDescriptor *)invitation {
    DDLogVerbose(@"%@ onInviteGroup: %@", LOG_TAG, invitation);
    
    for (TLContact *contact in self.contactInvitations) {
        if ([contact.uuid isEqual:invitation.memberTwincodeId]) {
            [self.contactInvitations removeObject:contact];
            break;
        }
    }
    
    if (self.contactInvitations.count == 0) {
        [self finish];
    }
}

- (void)onErrorLimitReached {
    DDLogVerbose(@"%@ onErrorLimitReached",LOG_TAG);
    
    if (self.searchController.isActive) {
        [self.searchController setActive:NO];
    }
    
    AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
    alertMessageView.tag = LIMIT_ALERT_VIEW_TAG;
    alertMessageView.alertMessageViewDelegate = self;
    [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:[NSString stringWithFormat:TwinmeLocalizedString(@"application_group_limit_reached", nil), [NSString convertWithLocale:[NSString stringWithFormat:@"%d", [self maxGroupMembers]]]]];
    [self.navigationController.view addSubview:alertMessageView];
    [alertMessageView showAlertView];
}

- (void)onGetContacts:(NSArray *)contacts {
    DDLogVerbose(@"%@ onGetContacts: %@", LOG_TAG, contacts);
    
    self.refreshTableScheduled = YES;
    for (TLContact *contact in contacts) {
        [self updateUIContact:contact avatar:nil];
    }
    
    for (NSUUID *uuid in self.pendingInvitations.allKeys) {
        for (UIContact *uiContact in self.uiContacts) {
            if ([uiContact.contact.uuid isEqual:uuid]) {
                [self.uiMembers addObject:uiContact];
                break;
            }
        }
    }
    
    self.refreshTableScheduled = NO;
    [self.tableView reloadData];
    [self updateSelectedMemberView];
}

- (void)updateUIContact:(nonnull TLContact *)contact avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ updateUIContact: %@", LOG_TAG, contact);
    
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
    if (!avatar) {
        [self.groupService getImageWithContact:contact withBlock:^(UIImage *image) {
            [uiContact updateAvatar:image];
            [self refreshTable];
        }];
    } else {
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

- (void)updateUIContactWithGroupMember:(TLGroupMember *)contact avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ updateUIContactWithGroupMember: %@", LOG_TAG, contact);
    
    UIContact *uiContact = nil;
    for (UIContact *lUIContact in self.uiInvitedMembers) {
        if ([lUIContact.contact.uuid isEqual:contact.uuid]) {
            uiContact = lUIContact;
            break;
        }
    }
    
    // TBD Sort using id order when name are equals
    if (uiContact)  {
        [self.uiInvitedMembers removeObject:uiContact];
        [uiContact setContact:contact];
    } else {
        uiContact = [[UIContact alloc] initWithContact:contact];
    }
    if (!avatar) {
        [self.groupService getImageWithGroupMember:contact withBlock:^(UIImage *image) {
            [uiContact updateAvatar:image];
            [self refreshTable];
        }];
    } else {
        [uiContact updateAvatar:avatar];
    }
    
    BOOL added = NO;
    NSInteger count = self.uiInvitedMembers.count;
    for (NSInteger i = 0; i < count; i++) {
        UIContact *lUIContact = self.uiInvitedMembers[i];
        if ([lUIContact.name caseInsensitiveCompare:uiContact.name] == NSOrderedDescending) {
            [self.uiInvitedMembers insertObject:uiContact atIndex:i];
            added = YES;
            break;
        }
    }
    if (!added) {
        [self.uiInvitedMembers addObject:uiContact];
    }
}

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.tableView reloadData];
        });
    }
}

#pragma mark - UITextFieldDelegate

-(BOOL)textFieldShouldReturn:(UITextField *)textField {
    DDLogVerbose(@"%@ textFieldShouldReturn: %@", LOG_TAG, textField);
    
    [textField resignFirstResponder];
    return NO;
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    DDLogVerbose(@"%@ textFieldDidEndEditing: %@", LOG_TAG, textField);
}

#pragma mark - UISearchBarDelegate

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    DDLogVerbose(@"%@ searchBar: %@ textDidChange: %@", LOG_TAG, searchBar, searchText);
    
    [self.uiContacts removeAllObjects];
    
    if (![searchText isEqualToString:@""]) {
        [self.groupService findContactsByName:searchText];
    } else {
        [self.groupService getContacts];
    }
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    DDLogVerbose(@"%@ searchBarCancelButtonClicked: %@", LOG_TAG, searchBar);
    
    [self.groupService getContacts];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return self.uiContacts.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    
    return Design.CELL_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    AddGroupMemberCell *addGroupMemberCell = (AddGroupMemberCell *)[tableView dequeueReusableCellWithIdentifier:ADD_GROUP_MEMBER_CELL_IDENTIFIER];
    if (!addGroupMemberCell) {
        addGroupMemberCell = [[AddGroupMemberCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:ADD_GROUP_MEMBER_CELL_IDENTIFIER];
    }
    
    UIContact *uiContact = self.uiContacts[indexPath.row];
    BOOL hideSeparator = indexPath.row + 1 == self.uiContacts.count ? YES : NO;
    [addGroupMemberCell bindWithName:uiContact.name avatar:uiContact.avatar isCertified:uiContact.isCertified hideSeparator:hideSeparator];
    if ([self isSelectedContact:uiContact]) {
        [addGroupMemberCell setChecked:YES];
    } else {
        [addGroupMemberCell setChecked:NO];
    }
    
    if (self.group && [self isInvitedContact:uiContact]) {
        [addGroupMemberCell setChecked:YES];
        [addGroupMemberCell setSelectable:NO];
    }
    
    return addGroupMemberCell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    [self.tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    UIContact *member = [self.uiContacts objectAtIndex:indexPath.row];
    if (self.group && [self isInvitedContact:member]) {
        return;
    }
    
    AddGroupMemberCell *addGroupMemberCell = [self.tableView cellForRowAtIndexPath:indexPath];
    NSInteger indexContact = [self indexForMember:member];
    if (indexContact != -1) {
        [self.uiMembers removeObjectAtIndex:indexContact];
        if ([addGroupMemberCell isKindOfClass:[AddGroupMemberCell class]]) {
            [addGroupMemberCell setChecked:NO];
        }
        
    } else {
        BOOL isMaxGroupMembers = NO;
        int maxGroupMembers = [self maxGroupMembers];
        if (self.group) {
            int selectedMembersCount = (int) (self.uiMembers.count - self.uiInvitedMembers.count);
            if (([self.groupConversation groupMembersWithFilter:TLGroupMemberFilterTypeJoinedMembers].count + selectedMembersCount) >= maxGroupMembers) {
                isMaxGroupMembers  = YES;
            }
        } else if ((self.uiMembers.count + 1) >= maxGroupMembers) {
            isMaxGroupMembers  = YES;
        }
        
        if (isMaxGroupMembers) {
            if (self.searchController.isActive) {
                [self.searchController setActive:NO];
            }
            
            AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
            alertMessageView.alertMessageViewDelegate = self;
            [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:[NSString stringWithFormat:TwinmeLocalizedString(@"application_group_limit_reached", nil), [NSString convertWithLocale:[NSString stringWithFormat:@"%d", maxGroupMembers]]]];
            [self.navigationController.view addSubview:alertMessageView];
            [alertMessageView showAlertView];
            
            return;
        }
        
        [self.uiMembers addObject:member];
        
        if ([addGroupMemberCell isKindOfClass:[AddGroupMemberCell class]]) {
            [addGroupMemberCell setChecked:YES];
        }
    }
    
    [self updateSelectedMemberView];
    if (indexContact == -1 && self.uiMembers.count > 0) {
        NSIndexPath *lastIndexPath = [NSIndexPath indexPathForItem:self.uiMembers.count - 1 inSection:0];
        [self.selectedCollectionView layoutIfNeeded];
        [self.selectedCollectionView scrollToItemAtIndexPath:lastIndexPath atScrollPosition:UICollectionViewScrollPositionRight animated:YES];
    }
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    return self.uiMembers.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);
    
    CGFloat heightCell = DESIGN_COLLECTION_CELL_HEIGHT * Design.HEIGHT_RATIO;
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
    
    SelectedGroupMemberCell *groupMemberCell = [collectionView dequeueReusableCellWithReuseIdentifier:SELECTED_GROUP_MEMBER_CELL_IDENTIFIER forIndexPath:indexPath];
    
    if (indexPath.row >= self.uiMembers.count) {
        [groupMemberCell bindWithAvatar:nil];
        return groupMemberCell;
    }

    UIContact *uiMember = self.uiMembers[indexPath.row];
    UIImage *avatar = uiMember.avatar;
    [groupMemberCell bindWithAvatar:avatar];

    return groupMemberCell;
}

#pragma mark - AlertMessageViewDelegate

- (void)didCloseAlertMessage:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didCloseAlertMessage: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView closeAlertView];
}

- (void)didFinishCloseAlertMessageAnimation:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didFinishCloseAlertMessageAnimation: %@", LOG_TAG, alertMessageView);
    
    if (alertMessageView.tag == LIMIT_ALERT_VIEW_TAG) {
        [alertMessageView removeFromSuperview];
        
        [self finish];
    } else {
        [alertMessageView removeFromSuperview];
    }
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.definesPresentationContext = YES;
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.font = Design.FONT_BOLD34;
    
    if (@available(iOS 26.0, *)) {
        self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
    } else {
        self.titleLabel.textColor = [UIColor whiteColor];
    }
    
    self.titleLabel.text = TwinmeLocalizedString(@"add_group_member_view_title", nil);
    self.titleLabel.numberOfLines = 2;
    
    self.navigationItem.titleView = self.titleLabel;
    
    self.cancelBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:TwinmeLocalizedString(@"application_cancel", nil) style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelTapGesture:)];
    self.navigationItem.leftBarButtonItem = self.cancelBarButtonItem;
        
    self.searchController = [[UISearchController alloc]initWithSearchResultsController:nil];
    self.searchController.searchBar.delegate = self;
    self.searchController.searchBar.searchBarStyle = UISearchBarStyleProminent;
    self.searchController.obscuresBackgroundDuringPresentation = NO;
    self.searchController.searchBar.placeholder = TwinmeLocalizedString(@"application_search_hint", nil);
    self.searchController.searchBar.backgroundColor = [UIColor clearColor];
    self.searchController.searchBar.searchTextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.searchController.searchBar.searchTextField.tintColor = [UIColor darkGrayColor];
    self.searchController.searchBar.translucent = NO;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    self.navigationItem.searchController = self.searchController;
    
    if (@available(iOS 26.0, *)) {
        self.navigationItem.searchBarPlacementAllowsToolbarIntegration = NO;
    }
    
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.sectionHeaderHeight = 0;
    self.tableView.sectionFooterHeight = 0;
    
    [self.tableView registerNib:[UINib nibWithNibName:@"AddGroupMemberCell" bundle:nil] forCellReuseIdentifier:ADD_GROUP_MEMBER_CELL_IDENTIFIER];
    
    
    self.selectedCollectionViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.selectedCollectionViewHeightConstraint.constant = DESIGN_COLLECTION_CELL_HEIGHT * Design.HEIGHT_RATIO;
    
    UICollectionViewFlowLayout* viewFlowLayout = [[UICollectionViewFlowLayout alloc] init];
    [viewFlowLayout setScrollDirection:UICollectionViewScrollDirectionHorizontal];
    [viewFlowLayout setMinimumInteritemSpacing:0];
    [viewFlowLayout setMinimumLineSpacing:0];
    CGFloat heightCell = DESIGN_COLLECTION_CELL_HEIGHT * Design.HEIGHT_RATIO;
    [viewFlowLayout setItemSize:CGSizeMake(heightCell, heightCell)];
    
    [self.selectedCollectionView setCollectionViewLayout:viewFlowLayout];
    self.selectedCollectionView.dataSource = self;
    self.selectedCollectionView.backgroundColor = Design.WHITE_COLOR;
    [self.selectedCollectionView registerNib:[UINib nibWithNibName:@"SelectedGroupMemberCell" bundle:nil] forCellWithReuseIdentifier:SELECTED_GROUP_MEMBER_CELL_IDENTIFIER];
    
    self.separatorViewHeightConstraint.constant = Design.SEPARATOR_HEIGHT;
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    
    self.bottomViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.bottomViewBottomConstraint.constant = 0;

    self.bottomView.backgroundColor = Design.WHITE_COLOR;
    self.bottomView.hidden = YES;
    
    self.addViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.addViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.addViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.addView.backgroundColor = Design.MAIN_COLOR;
    self.addView.clipsToBounds = YES;
    self.addView.layer.cornerRadius =  self.addViewHeightConstraint.constant * 0.5f;
    self.addView.accessibilityLabel = TwinmeLocalizedString(@"application_ok", nil);
    self.addView.isAccessibilityElement = YES;
    [self.addView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSaveTapGesture:)]];
    
    self.addLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.addLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.addLabel.font = Design.FONT_BOLD36;
    self.addLabel.textColor = [UIColor whiteColor];
    self.addLabel.text = TwinmeLocalizedString(@"application_ok", nil);
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    if (self.groupService) {
        [self.groupService dispose];
        self.groupService = nil;
    }
    
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handleCancelTapGesture:(UIButton *)sender {
    DDLogVerbose(@"%@ handlecancelTapGesture: %@", LOG_TAG, sender);
    
    [self finish];
}

- (void)handleSaveTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSaveTapGesture: %@", LOG_TAG, sender);
    
    if (self.group) {
        [self.contactInvitations removeAllObjects];
        for (UIContact *contact in self.uiMembers) {
            if (![self isInvitedContact:contact] && [(NSObject *)contact.contact isKindOfClass:[TLContact class]]) {
                [self.contactInvitations addObject:contact.contact];
            }
        }
        [self.groupService inviteGroupWithContacts:self.contactInvitations];
    } else {
        [self dismissViewControllerAnimated:YES completion:^{
            [self.groupService dispose];
            [self.addGroupMemberDelegate addGroupMemberViewController:self didFinishPickingMembers:self.uiMembers];
        }];
    }
}

- (void)updateSelectedMemberView {
    DDLogVerbose(@"%@ updateSelectedMemberView", LOG_TAG);
        
    int memberCount = (int) self.uiMembers.count;
    if (self.fromCreateGroup) {
        memberCount++;
    }
    
    NSMutableAttributedString *titleAttributedString = [[NSMutableAttributedString alloc] initWithString:TwinmeLocalizedString(@"add_group_member_view_title", nil) attributes:[NSDictionary dictionaryWithObject:Design.FONT_BOLD34 forKey:NSFontAttributeName]];
    [titleAttributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:@"\n"]];
    [titleAttributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:[NSString stringWithFormat:@"%d / %d", memberCount, [self maxGroupMembers]] attributes:[NSDictionary dictionaryWithObject:Design.FONT_REGULAR30 forKey:NSFontAttributeName]]];
    self.titleLabel.attributedText = titleAttributedString;
    [self.titleLabel sizeToFit];
    self.navigationItem.titleView = self.titleLabel;

    [self.tableView reloadData];
    [self.selectedCollectionView reloadData];
    [self updateBottomHeight];
}

- (void)updateBottomHeight {
    DDLogVerbose(@"%@ updateBottomHeight", LOG_TAG);
    
    UIWindow *window = [self currentWindow];
    CGFloat safeAreaInset;
    if (window) {
        safeAreaInset = window.safeAreaInsets.bottom;
    } else {
        safeAreaInset = self.view.safeAreaInsets.bottom;
    }
    
    CGFloat selectedContactsHeight = self.selectedCollectionViewTopConstraint.constant + self.selectedCollectionViewHeightConstraint.constant + (self.keyboardHidden ? safeAreaInset : 0);
    CGFloat bottomViewHeight = MAX(selectedContactsHeight, self.addViewHeightConstraint.constant);
    
    self.bottomViewHeightConstraint.constant = bottomViewHeight;
    self.bottomView.hidden = self.uiMembers.count == 0;
    self.tableViewBottomConstraint.constant = self.bottomView.hidden ? 0 : bottomViewHeight + self.bottomViewBottomConstraint.constant;
}

- (BOOL)isSelectedContact:(UIContact *)contact {
    DDLogVerbose(@"%@ isSelectedContact: %@", LOG_TAG, contact);
    
    for (UIContact *member in self.uiMembers) {
        if ([contact.contact.uuid isEqual:member.contact.uuid]) {
            return YES;
        }
    }
    return NO;
}

- (BOOL)isInvitedContact:(UIContact *)contact {
    DDLogVerbose(@"%@ isInvitedContact: %@", LOG_TAG, contact);
    
    for (UIContact *member in self.uiInvitedMembers) {
        if ([contact.contact.uuid isEqual:member.contact.uuid]) {
            return YES;
        }
    }
    
    for (NSUUID *uuid in self.pendingInvitations.allKeys) {
        if ([contact.contact.uuid isEqual:uuid]) {
            return YES;
        }
    }
    
    return NO;
}

- (NSInteger)indexForMember:(UIContact *)contact {
    DDLogVerbose(@"%@ indexForMember: %@", LOG_TAG, contact);
    
    int index = -1;
    for (UIContact *member in self.uiMembers) {
        index++;
        if ([contact.contact.uuid isEqual:member.contact.uuid]) {
            return index;
        }
    }
    return -1;
}

- (int)maxGroupMembers {
    
    return self.group ? [self.group maxGroupMembers] : [TLConversationService MAX_GROUP_MEMBERS];
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
        
    [self.tableView reloadData];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.searchController.searchBar.barTintColor = Design.NAVIGATION_BAR_BACKGROUND_COLOR;
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    self.searchController.searchBar.backgroundColor = [UIColor clearColor];
    self.searchController.searchBar.searchTextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.searchController.searchBar.searchTextField.textColor = Design.FONT_COLOR_DEFAULT;
    
    if (@available(iOS 26.0, *)) {
        self.searchController.searchBar.searchTextField.backgroundColor = [UIColor clearColor];
    } else {
        self.searchController.searchBar.searchTextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    }
    
    UIImageView *glassIconImageView = (UIImageView *)self.searchController.searchBar.searchTextField.leftView;
    glassIconImageView.image = [glassIconImageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    glassIconImageView.tintColor = Design.PLACEHOLDER_COLOR;
    
    if ([self.twinmeApplication darkModeEnable:[self currentSpaceSettings]]) {
        self.searchController.searchBar.keyboardAppearance = UIKeyboardAppearanceDark;
    } else {
        self.searchController.searchBar.keyboardAppearance = UIKeyboardAppearanceLight;
    }
}

@end
