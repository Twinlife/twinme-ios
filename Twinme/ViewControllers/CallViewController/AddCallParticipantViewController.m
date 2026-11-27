/*
 *  Copyright (c) 2022-2024 twinlife SA.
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
#import <Twinme/TLSpace.h>
#import <Twinme/UIImage+Resize.h>

#import <Utils/NSString+Utils.h>

#import "AddCallParticipantViewController.h"

#import "AddGroupMemberCell.h"
#import "SelectedGroupMemberCell.h"

#import <TwinmeCommon/AlertMessageView.h>
#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/CallParticipantService.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/UIContact.h>
#import <TwinmeCommon/UIColor+Hex.h>

#import "SpacesViewController.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *ADD_GROUP_MEMBER_CELL_IDENTIFIER = @"AddGroupMemberCellIdentifier";
static NSString *SELECTED_GROUP_MEMBER_CELL_IDENTIFIER = @"SelectedGroupMemberCellIdentifier";

static CGFloat DESIGN_RIGHT_BUTTON_WIDTH = 70.0;
static CGFloat DESIGN_RIGHT_BUTTON_HEIGHT = 44.0;
static CGFloat DESIGN_AVATAR_HEIGHT = 32.0;
static CGFloat DESIGN_TABLE_VIEW_TOP = 40;
static CGFloat DESIGN_COLLECTION_CELL_HEIGHT = 116;

@interface AddCallParticipantViewController() <UITableViewDelegate, UITableViewDataSource, UISearchBarDelegate, UICollectionViewDataSource, CallParticipantServiceDelegate, SpacesPickerDelegate, AlertMessageViewDelegate>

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

@property (nonatomic) UIImageView *spaceAvatarImageView;
@property (nonatomic) UILabel *spaceAvatarLabel;
@property (nonatomic) UIBarButtonItem *cancelBarButtonItem;
@property (nonatomic) UISearchController *searchController;

@property (nonatomic) TLSpace *space;
@property (nonatomic) NSMutableArray *uiContacts;
@property (nonatomic) NSMutableArray *uiSelectedContacts;
@property (nonatomic) BOOL hasSpaceSection;
@property (nonatomic) BOOL refreshTableScheduled;
@property (nonatomic) BOOL keyboardHidden;

@property (nonatomic) CallParticipantService *callParticipantService;

@end

//
// Implementation: AddCallParticipantViewController
//

#undef LOG_TAG
#define LOG_TAG @"AddCallParticipantViewController"

@implementation AddCallParticipantViewController

#pragma mark - UIViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _uiContacts = [[NSMutableArray alloc] init];
        _uiSelectedContacts = [[NSMutableArray alloc] init];
        _refreshTableScheduled = NO;
        _keyboardHidden = YES;
        
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        _hasSpaceSection = [mainViewController numberSpaces:NO] > 1;
        
        _callParticipantService = [[CallParticipantService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
    [self updateWithSpace:self.currentSpace];
    [self.callParticipantService getContacts:self.space];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillAppear:animated];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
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
    CGFloat bottomViewHeight = self.uiSelectedContacts.count > 0 ? self.bottomViewHeightConstraint.constant + self.bottomViewBottomConstraint.constant : 0;
    self.tableViewBottomConstraint.constant = self.view.frame.size.height - [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y - bottomViewHeight;
}

#pragma mark - AcceptInvitationServiceDelegate

- (void)onGetContacts:(nonnull NSArray *)contacts {
    DDLogVerbose(@"%@ onGetContacts: %@", LOG_TAG, contacts);
    
    self.refreshTableScheduled = YES;
    for (TLContact *contact in contacts) {
        [self updateUIContact:contact avatar:nil];
    }
    
    self.refreshTableScheduled = NO;
    [self.selectedCollectionView reloadData];
    [self updateBottomHeight];
    [self.tableView reloadData];
}

- (void)updateWithSpace:(nonnull TLSpace *)space {
    DDLogVerbose(@"%@ updateWithSpace: %@", LOG_TAG, space);
    
    self.space = space;
    [self updateBarButtonItem:space];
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
    if (!avatar && [contact hasPeer]) {
        [self.callParticipantService getImageWithContact:contact withBlock:^(UIImage *image) {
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
    
    if ([self.participantsUUID containsObject:contact.peerTwincodeOutboundId] && ![self isSelectedContact:uiContact]) {
        [self.uiSelectedContacts addObject:uiContact];
    }
}

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.selectedCollectionView reloadData];
            [self.tableView reloadData];
        });
    }
}

#pragma mark - UISearchBarDelegate

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    DDLogVerbose(@"%@ searchBar: %@ textDidChange: %@", LOG_TAG, searchBar, searchText);
    
    [self.uiContacts removeAllObjects];
    
    if (![searchText isEqualToString:@""]) {
        [self.callParticipantService findContactsByName:searchText space:self.space];
    } else {
        [self.callParticipantService getContacts:self.space];
    }
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    DDLogVerbose(@"%@ searchBarCancelButtonClicked: %@", LOG_TAG, searchBar);
    
    [self.callParticipantService getContacts:self.space];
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
    
    TLContact *contact = (TLContact *)uiContact.contact;
    if ([self.participantsUUID containsObject:contact.peerTwincodeOutboundId]) {
        [addGroupMemberCell setSelectable:NO];
    } else {
        [addGroupMemberCell setSelectable:YES];
    }
    
    return addGroupMemberCell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    [self.tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    UIContact *selectContact = [self.uiContacts objectAtIndex:indexPath.row];
    TLContact *contact = (TLContact *)selectContact.contact;
    if ([self.participantsUUID containsObject:contact.peerTwincodeOutboundId]) {
        return;
    }

    AddGroupMemberCell *addGroupMemberCell = [self.tableView cellForRowAtIndexPath:indexPath];
    NSInteger indexContact = [self indexForSelectedContact:selectContact];
    if (indexContact != -1) {
        NSIndexPath *deletedIndexPath = [NSIndexPath indexPathForItem:indexContact inSection:0];
        [self.uiSelectedContacts removeObjectAtIndex:indexContact];
        [self.selectedCollectionView deleteItemsAtIndexPaths:@[deletedIndexPath]];
        [addGroupMemberCell setChecked:NO];
    } else {
        [self.uiSelectedContacts addObject:selectContact];
        NSIndexPath *insertedIndexPath = [NSIndexPath indexPathForItem:self.uiSelectedContacts.count - 1 inSection:0];
        [self.selectedCollectionView insertItemsAtIndexPaths:@[insertedIndexPath]];
        [self.selectedCollectionView scrollToItemAtIndexPath:insertedIndexPath atScrollPosition:UICollectionViewScrollPositionRight animated:YES];
        [addGroupMemberCell setChecked:YES];
    }
    
    [self updateBottomHeight];
    
    [self.tableView reloadData];
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    return self.uiSelectedContacts.count;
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
    
    UIContact *uiMember = self.uiSelectedContacts[indexPath.row];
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
    
    [alertMessageView removeFromSuperview];
    
    [self finish];
}

#pragma mark - SpacesPickerDelegate

- (void)didSelectSpace:(TLSpace *)space {
    DDLogVerbose(@"%@ didSelectSpace: %@", LOG_TAG, space);
    
    [self.uiContacts removeAllObjects];
    [self.uiSelectedContacts removeAllObjects];
    [self.selectedCollectionView reloadData];
    [self updateBottomHeight];
    [self updateWithSpace:space];
    [self.callParticipantService getContacts:self.space];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.definesPresentationContext = YES;
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"add_call_participant_view_title", nil)];
    
    self.cancelBarButtonItem = [[UIBarButtonItem alloc]initWithTitle:TwinmeLocalizedString(@"application_cancel", nil) style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelTapGesture:)];
    self.navigationItem.leftBarButtonItem = self.cancelBarButtonItem;
    
    if (self.hasSpaceSection) {
        CGFloat customRightViewWidth = DESIGN_RIGHT_BUTTON_WIDTH * Design.WIDTH_RATIO;
        UIView *customRightView = [[UIView alloc]initWithFrame:CGRectMake(0, 0, customRightViewWidth, DESIGN_RIGHT_BUTTON_HEIGHT)];
        customRightView.userInteractionEnabled = YES;
        UITapGestureRecognizer *avatarGestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSpaceTapGesture:)];
        [customRightView addGestureRecognizer:avatarGestureRecognizer];
        customRightView.isAccessibilityElement = YES;
        
        self.spaceAvatarImageView = [[UIImageView alloc]initWithFrame:CGRectMake(0, 0, DESIGN_AVATAR_HEIGHT, DESIGN_AVATAR_HEIGHT)];
        self.spaceAvatarImageView.clipsToBounds = YES;
        self.spaceAvatarImageView.userInteractionEnabled = YES;
        self.spaceAvatarImageView.layer.cornerRadius = Design.SPACE_RADIUS_RATIO * DESIGN_AVATAR_HEIGHT;
        [customRightView addSubview:self.spaceAvatarImageView];
        self.spaceAvatarImageView.center = CGPointMake(customRightView.frame.size.width * 0.5, customRightView.frame.size.height * 0.5);
        
        self.spaceAvatarLabel = [[UILabel alloc]initWithFrame:CGRectMake(0, 0, DESIGN_AVATAR_HEIGHT, DESIGN_AVATAR_HEIGHT)];
        self.spaceAvatarLabel.textColor = [UIColor whiteColor];
        self.spaceAvatarLabel.font = Design.FONT_BOLD36;
        self.spaceAvatarLabel.textAlignment = NSTextAlignmentCenter;
        [customRightView addSubview:self.spaceAvatarLabel];
        self.spaceAvatarLabel.center = CGPointMake(customRightView.frame.size.width * 0.5, customRightView.frame.size.height * 0.5);
        
        UIBarButtonItem *rightBarButtonItem = [[UIBarButtonItem alloc]initWithCustomView:customRightView];
        if (@available(iOS 26.0, *)) {
            rightBarButtonItem.hidesSharedBackground = YES;
        }
        self.navigationItem.rightBarButtonItem = rightBarButtonItem;
        
        [self updateBarButtonItem:self.currentSpace];
    }
    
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
    
    if (self.callParticipantService) {
        [self.callParticipantService dispose];
        self.callParticipantService = nil;
    }
    
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}

- (void)updateBarButtonItem:(nonnull TLSpace *)space {
    DDLogVerbose(@"%@ updateBarButtonItem", LOG_TAG);
    
    if (space.avatarId) {
        self.spaceAvatarLabel.hidden = YES;
        self.spaceAvatarImageView.layer.borderColor = [UIColor clearColor].CGColor;
        self.spaceAvatarImageView.layer.borderWidth = 0.0;
        [self.callParticipantService getImageWithSpace:space withBlock:^(UIImage *image) {
            self.spaceAvatarImageView.image = image;
        }];
    } else {
        self.spaceAvatarImageView.image = nil;
        self.spaceAvatarLabel.hidden = NO;
        self.spaceAvatarImageView.layer.borderColor = [UIColor whiteColor].CGColor;
        self.spaceAvatarImageView.layer.borderWidth = 1.0;
        if (space.settings.style) {
            self.spaceAvatarImageView.backgroundColor = [UIColor colorWithHexString:space.settings.style alpha:1.0];
        } else {
            self.spaceAvatarImageView.backgroundColor = Design.MAIN_COLOR;
        }
        
        self.spaceAvatarLabel.text = [NSString firstCharacter:space.settings.name];
    }
}

- (void)handleCancelTapGesture:(UIButton *)sender {
    DDLogVerbose(@"%@ handlecancelTapGesture: %@", LOG_TAG, sender);
    
    [self finish];
}

- (void)handleSaveTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSaveTapGesture: %@", LOG_TAG, sender);
    
    NSMutableArray *selectedContacts = [self getNewSelectedContacts];
    if (selectedContacts.count > 0) {
        [self.addCallParticipantDelegate addParticipantsToCall:selectedContacts];
        [self finish];
    }
}

- (void)handleSpaceTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSpaceTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self hapticFeedBack:UIImpactFeedbackStyleMedium];
        
        SpacesViewController *spacesViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"SpacesViewController"];
        spacesViewController.pickerMode = YES;
        spacesViewController.spacesPickerDelegate = self;
        TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc] initWithRootViewController:spacesViewController];
        [self presentViewController:navigationController animated:YES completion:nil];
    }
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
    self.bottomView.hidden = self.uiSelectedContacts.count == 0;
    self.tableViewBottomConstraint.constant = self.bottomView.hidden ? 0 : bottomViewHeight + self.bottomViewBottomConstraint.constant;
}

- (BOOL)isSelectedContact:(UIContact *)contact {
    DDLogVerbose(@"%@ isSelectedContact: %@", LOG_TAG, contact);
    
    for (UIContact *uiContact in self.uiSelectedContacts) {
        if ([contact.contact.uuid isEqual:uiContact.contact.uuid]) {
            return YES;
        }
    }
    return NO;
}

- (NSInteger)indexForSelectedContact:(UIContact *)contact {
    DDLogVerbose(@"%@ indexForSelectedContact: %@", LOG_TAG, contact);
    
    int index = -1;
    for (UIContact *uiContact in self.uiSelectedContacts) {
        index++;
        if ([contact.contact.uuid isEqual:uiContact.contact.uuid]) {
            return index;
        }
    }
    return -1;
}

- (NSMutableArray *)getNewSelectedContacts {
    DDLogVerbose(@"%@ getNewSelectedContacts", LOG_TAG);
    
    NSMutableArray *uiSelectedContacts = [[NSMutableArray alloc]init];
    
    for (UIContact *uiContact in self.uiSelectedContacts) {
        TLContact *contact = (TLContact *)uiContact.contact;
        
        if (![self.participantsUUID containsObject:contact.peerTwincodeOutboundId]) {
            [uiSelectedContacts addObject:uiContact.contact];
        }
    }
    
    return uiSelectedContacts;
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
    self.searchController.searchBar.searchTextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.searchController.searchBar.searchTextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.searchController.searchBar.searchTextField.textColor = Design.FONT_COLOR_DEFAULT;
    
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
