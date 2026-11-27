/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <CocoaLumberjack.h>

#import <MobileCoreServices/UTCoreTypes.h>
#import <MobileCoreServices/UTType.h>

#import <Twinme/TLProfile.h>
#import <Twinme/TLContact.h>
#import <Twinme/TLGroup.h>

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/ContactsService.h>

#import "NewConversationViewController.h"
#import <TwinmeCommon/ConversationViewController.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>
#import "CreateGroupViewController.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/UIColor+Hex.h>

#import "AddContactCell.h"
#import <TwinmeCommon/ContactCell.h>
#import <TwinmeCommon/UIContact.h>
#import <TwinmeCommon/ApplicationDelegate.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *ADD_CONTACT_CELL_IDENTIFIER = @"AddContactCellIdentifier";
static NSString *CONTACT_CELL_IDENTIFIER = @"ContactCellIdentifier";
static NSString *SETTINGS_SECTION_HEADER_VIEW_IDENTIFIER = @"SettingsSectionHeaderViewIdentifier";

static const int NEW_CONVERSATION_VIEW_SECTION_COUNT = 2;

static const int CREATE_GROUP_SECTION = 0;
static const int CONTACTS_VIEW_SECTION = 1;

//
// Interface: NewConversationViewController ()
//

@interface NewConversationViewController () <ContactsServiceDelegate, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate>

@property (weak, nonatomic) IBOutlet UITableView *contactsTableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *contactsTableViewBottomConstraint;
@property (nonatomic) UISearchController *searchController;
@property (nonatomic) UIBarButtonItem *cancelBarButtonItem;

@property (nonatomic) BOOL uiInitialized;
@property (nonatomic) NSMutableArray<UIContact *> *uiContacts;
@property (nonatomic) NSMutableArray<UIContact *> *uiGroups;
@property (nonatomic) UIContact *selectedContact;

@property (nonatomic) ContactsService *contactsService;
@property (nonatomic) BOOL needRefresh;
@property (nonatomic) BOOL refreshTableScheduled;
@property (nonatomic) BOOL keyboardHidden;

@end

//
// Implementation: NewConversationViewController
//

#undef LOG_TAG
#define LOG_TAG @"NewConversationViewController"

@implementation NewConversationViewController

#pragma mark - UIViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _uiContacts = [[NSMutableArray alloc] init];
        _uiGroups = [[NSMutableArray alloc] init];
        _needRefresh = NO;
        _refreshTableScheduled = NO;
        _keyboardHidden = YES;
        
        _contactsService = [[ContactsService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    if (self.needRefresh) {
        self.needRefresh = NO;
        [self.contactsService getContacts];
    }
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    
    [super viewWillAppear:animated];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %d", LOG_TAG, animated);
    
    self.needRefresh = YES;
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
    
    [super viewWillDisappear:animated];
}

- (void)keyboardWillShow:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillShow: %@", LOG_TAG, notification);
    
    if (!self.keyboardHidden) {
        return;
    }
    
    self.keyboardHidden = NO;
    NSDictionary *info = [notification userInfo];
    CGSize keyboardSize = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size;
    self.contactsTableViewBottomConstraint.constant = self.view.frame.size.height - [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y;
    
    if ([self.twinmeApplication getDefaultKeyboardHeight] != keyboardSize.height) {
        [self.twinmeApplication setDefaultKeyboardHeight:keyboardSize.height];
    }
}

- (void)keyboardWillHide:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillHide: %@", LOG_TAG, notification);
    
    self.keyboardHidden = YES;
    
    self.contactsTableViewBottomConstraint.constant = 0;
}

- (void)keyboardWillChangeFrame:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillChangeFrame: %@", LOG_TAG, notification);
    
    NSDictionary *info = [notification userInfo];
    self.contactsTableViewBottomConstraint.constant = self.view.frame.size.height - [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].origin.y;
}

#pragma mark - ContactsServiceDelegate

- (void)onSetCurrentSpace:(TLSpace *)space {
    DDLogVerbose(@"%@ onSetCurrentSpace: %@", LOG_TAG, space);
    
}

- (void)onUpdateSpace:(TLSpace *)space {
    DDLogVerbose(@"%@ onUpdateSpace: %@", LOG_TAG, space);
    
    [self.contactsTableView reloadData];
}

- (void)onGetContacts:(nonnull NSArray<TLContact *> *)contacts {
    DDLogVerbose(@"%@ onGetContacts: %@", LOG_TAG, contacts);
    
    [self.uiContacts removeAllObjects];
    
    self.refreshTableScheduled = YES;
    for (TLContact *contact in contacts) {
        if ([contact hasPeer]) {
            [self updateUIContact:contact avatar:nil];
        }
    }
    
    self.refreshTableScheduled = NO;
    [self.contactsTableView reloadData];
}

- (void)onCreateContact:(TLContact *)contact avatar:(UIImage *)avatar {
    DDLogVerbose(@"%@ onCreateContact: %@ avatar: %@", LOG_TAG, contact, avatar);
    
    [self updateUIContact:contact avatar:avatar];
    [self.contactsTableView reloadData];
}

- (void)onUpdateContact:(nonnull TLContact *)contact avatar:(nullable UIImage *)avatar {
    DDLogVerbose(@"%@ onUpdateContact: %@ avatar: %@", LOG_TAG, contact, avatar);
    
    [self updateUIContact:contact avatar:avatar];
    [self.contactsTableView reloadData];
}

- (void)onDeleteContact:(NSUUID *)contactId {
    DDLogVerbose(@"%@ onDeleteContact: %@", LOG_TAG, contactId);
    
    for (UIContact *uiContact in self.uiContacts) {
        if ([uiContact.contact.uuid isEqual:contactId]) {
            [self.uiContacts removeObject:uiContact];
            break;
        }
    }
    [self.contactsTableView reloadData];
}

- (void)updateUIContact:(nonnull TLContact *)contact avatar:(nullable UIImage *)avatar {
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
        [self.contactsService getImageWithContact:contact withBlock:^(UIImage *image) {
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

#pragma mark - UISearchBarDelegate

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    DDLogVerbose(@"%@ searchBar: %@ textDidChange: %@", LOG_TAG, searchBar, searchText);
    
    if (![searchText isEqualToString:@""]) {
        [self.contactsService findContactsByName:searchText];
    } else {
        [self.contactsService getContacts];
    }
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    DDLogVerbose(@"%@ searchBarCancelButtonClicked: %@", LOG_TAG, searchBar);
    
    [self.contactsService getContacts];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return NEW_CONVERSATION_VIEW_SECTION_COUNT;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CREATE_GROUP_SECTION) {
        return 1;
    }
    else {
        return self.uiContacts.count;
    }
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CREATE_GROUP_SECTION) {
        return CGFLOAT_MIN;
    }
    return Design.SECTION_TAB_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    
    if (indexPath.section == CREATE_GROUP_SECTION) {
        return UITableViewAutomaticDimension;
    }
    
    return Design.CELL_HEIGHT;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == CREATE_GROUP_SECTION) {
        return [UIView new];
    }
    
    UITableViewHeaderFooterView *headerView = [tableView dequeueReusableHeaderFooterViewWithIdentifier:SETTINGS_SECTION_HEADER_VIEW_IDENTIFIER];
    SettingsSectionHeaderView *settingsSectionHeaderView = nil;
    if ([headerView isKindOfClass:[SettingsSectionHeaderView class]]) {
        settingsSectionHeaderView = (SettingsSectionHeaderView *)headerView;
    } else {
        settingsSectionHeaderView = [[SettingsSectionHeaderView alloc] initWithReuseIdentifier:SETTINGS_SECTION_HEADER_VIEW_IDENTIFIER];
    }
    
    NSString *sectionName = @"";
    switch (section) {
        case CONTACTS_VIEW_SECTION: {
            if (self.uiContacts.count > 0) {
                sectionName = TwinmeLocalizedString(@"share_view_contact_list", nil);
            }
            break;
        }
        default:
            break;
    }
    
    [settingsSectionHeaderView bindWithTitle:sectionName backgroundColor:Design.WHITE_COLOR hideSeparator:YES uppercaseString:YES];
    
    return settingsSectionHeaderView;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == CREATE_GROUP_SECTION) {
        AddContactCell *addContactCell = (AddContactCell *)[tableView dequeueReusableCellWithIdentifier:ADD_CONTACT_CELL_IDENTIFIER];
        if (!addContactCell) {
            addContactCell = [[AddContactCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:ADD_CONTACT_CELL_IDENTIFIER];
        }
        
        [addContactCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];

        [addContactCell bindWithTitle:TwinmeLocalizedString(@"main_view_add_group", nil) subTitle:TwinmeLocalizedString(@"create_group_view_subtitle", nil) icon:[UIImage imageNamed:@"GroupsIcon"]];
        [addContactCell applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
        [addContactCell configureContainerWithBackgroundColor:Design.ADD_CONTAINER_BACKGROUND_COLOR];
        [addContactCell configureContainerWithGradient];
        
        return addContactCell;
    } else {
        ContactCell *contactCell = (ContactCell *)[tableView dequeueReusableCellWithIdentifier:CONTACT_CELL_IDENTIFIER];
        if (!contactCell) {
            contactCell = [[ContactCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:CONTACT_CELL_IDENTIFIER];
        }
        
        UIContact *uiContact = nil;
        BOOL hideSeparator = NO;
        if (indexPath.section == CONTACTS_VIEW_SECTION) {
            uiContact = self.uiContacts[indexPath.row];
            hideSeparator = indexPath.row + 1 == self.uiContacts.count ? YES : NO;
        } else {
            uiContact = self.uiGroups[indexPath.row];
            hideSeparator = indexPath.row + 1 == self.uiGroups.count ? YES : NO;
        }
        
        [contactCell bindWithContact:uiContact hideSeparator:hideSeparator];
        [contactCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [contactCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
        NSInteger lastRow = indexPath.section == CONTACTS_VIEW_SECTION ? self.uiContacts.count - 1 : self.uiGroups.count - 1;
        contactCell.separatorView.hidden = indexPath.row == lastRow;
        
        return contactCell;
    }
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == CREATE_GROUP_SECTION) {
        [self handleCreateGroup];
    } else if (indexPath.section == CONTACTS_VIEW_SECTION) {
        UIContact *uiContact = self.uiContacts[indexPath.row];
        if ([uiContact.contact hasPeer]) {
            [self finish];
            [self dismissViewControllerAnimated:NO completion:^{
                ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
                MainViewController *mainViewController = delegate.mainViewController;
                TwinmeNavigationController *selectedNavigationController = mainViewController.selectedViewController;
                ConversationViewController *conversationViewController = (ConversationViewController *)[self.storyboard instantiateViewControllerWithIdentifier:@"ConversationViewController"];
                [conversationViewController initWithContact:uiContact.contact];
                [selectedNavigationController pushViewController:conversationViewController animated:YES];
            }];
        }
    }
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.definesPresentationContext = YES;
    self.view.backgroundColor = Design.WHITE_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"conversations_view_title", nil).capitalizedString];
    
    self.cancelBarButtonItem = [[UIBarButtonItem alloc]initWithTitle:TwinmeLocalizedString(@"application_cancel", nil) style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelTapGesture:)];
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
        self.navigationItem.preferredSearchBarPlacement = UINavigationItemSearchBarPlacementStacked;
    }
    
    self.contactsTableView.backgroundColor = Design.WHITE_COLOR;
    self.contactsTableView.delegate = self;
    self.contactsTableView.dataSource = self;
    self.contactsTableView.sectionHeaderHeight = 0;
    self.contactsTableView.sectionFooterHeight = 0;
    
    [self.contactsTableView registerNib:[UINib nibWithNibName:@"AddContactCell" bundle:nil] forCellReuseIdentifier:ADD_CONTACT_CELL_IDENTIFIER];
    [self.contactsTableView registerNib:[UINib nibWithNibName:@"ContactCell" bundle:nil] forCellReuseIdentifier:CONTACT_CELL_IDENTIFIER];
    [self.contactsTableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil]
        forHeaderFooterViewReuseIdentifier:SETTINGS_SECTION_HEADER_VIEW_IDENTIFIER];
    
    self.uiInitialized = YES;
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    [self.contactsService dispose];
}

- (void)handleCancelTapGesture:(UIButton *)sender {
    DDLogVerbose(@"%@ handlecancelTapGesture: %@", LOG_TAG, sender);
    
    [self finish];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handleCreateGroup {
    DDLogVerbose(@"%@ handleCreateGroup", LOG_TAG);
    
    CreateGroupViewController *createGroupViewController = [[UIStoryboard storyboardWithName:@"Group" bundle:nil] instantiateViewControllerWithIdentifier:@"CreateGroupViewController"];
    [self.navigationController pushViewController:createGroupViewController animated:YES];
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.contactsTableView reloadData];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
        
    self.view.backgroundColor = Design.WHITE_COLOR;
    self.contactsTableView.backgroundColor = Design.WHITE_COLOR;
    
    self.searchController.searchBar.backgroundColor = [UIColor clearColor];
    self.searchController.searchBar.searchTextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.searchController.searchBar.searchTextField.textColor = Design.FONT_COLOR_DEFAULT;
    
    if (@available(iOS 26.0, *)) {
        self.searchController.searchBar.searchTextField.backgroundColor = [UIColor clearColor];
        self.contactsTableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAutomatic;
        self.contactsTableView.backgroundColor = [UIColor clearColor];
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

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.contactsTableView reloadData];
        });
    }
}

@end
