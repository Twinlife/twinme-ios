/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLContact.h>
#import <Twinme/TLGroup.h>
#import <Twinme/TLGroupMember.h>
#import <Twinlife/TLTwincodeOutboundService.h>
#import <TwinmeCommon/AbstractTwinmeService+Protected.h>

#import <Utils/NSString+Utils.h>

#import "InfoMediaViewController.h"
#import "MessageSettingsViewController.h"

#import <TwinmeCommon/Item.h>
#import "ImageItem.h"
#import "PeerImageItem.h"
#import "VideoItem.h"
#import "PeerVideoItem.h"
#import "InfoAnnotationItem.h"
#import "InfoCopyItem.h"
#import "InfoDateItem.h"
#import "InfoDeletedItem.h"
#import "InfoEphemeralItem.h"
#import "InfoFileItem.h"
#import "InfoSectionItem.h"

#import "InfoDateItemCell.h"
#import "InfoFileItemCell.h"
#import "InfoIconItemCell.h"
#import "CopyItemCell.h"
#import "AnnotationInfoCell.h"
#import "SettingsItemCell.h"
#import "SubSectionCell.h"

#import "SwitchView.h"
#import "UIAnnotation.h"
#import <TwinmeCommon/UIReaction.h>

#import <TwinmeCommon/AsyncManager.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/InfoItemService.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *INFO_DATE_ITEM_CELL_IDENTIFIER = @"InfoDateItemCellIdentifier";
static NSString *COPY_ITEM_CELL_IDENTIFIER = @"CopyItemCellIdentifier";
static NSString *INFO_FILE_ITEM_CELL_IDENTIFIER = @"InfoFileItemCellIdentifier";
static NSString *INFO_ICON_ITEM_CELL_IDENTIFIER = @"InfoIconItemCellIdentifier";
static NSString *ANNOTATION_INFO_CELL_IDENTIFIER = @"AnnotationInfoCellIdentifier";
static NSString *SETTINGS_CELL_IDENTIFIER = @"SettingsCellIdentifier";
static NSString *SUBSECTION_CELL_IDENTIFIER = @"SubSectionCellIdentifier";

static CGFloat DESIGN_LEADING_DEFAULT_VALUE = 26.f;

//
// Interface: InfoMediaViewController ()
//

@interface InfoMediaViewController () <UITableViewDelegate, UITableViewDataSource, InfoItemServiceDelegate, SettingsActionDelegate>

@property (weak, nonatomic) IBOutlet UITableView *infoTableView;

@property (nonatomic) id<TLOriginator> contact;
@property (nonatomic) TLGroup *group;
@property (nonatomic) NSMutableDictionary *groupMembers;

@property (nonatomic) NSString *contactName;
@property (nonatomic) UIImage *contactAvatar;
@property (nonatomic) UIImage *identityAvatar;

@property (nonatomic) InfoItemService *infoItemService;
@property (nonatomic) BOOL canUpdateCopy;

@property (nonatomic, nonnull) NSMutableArray *items;

@end

//
// Implementation: InfoMediaViewController
//

#undef LOG_TAG
#define LOG_TAG @"InfoMediaViewController"

@implementation InfoMediaViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _infoItemService = [[InfoItemService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
        _canUpdateCopy = YES;
        _groupMembers = [[NSMutableDictionary alloc]init];
        _items = [[NSMutableArray alloc]init];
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
    
    [super viewWillAppear:animated];
    
    [self.infoTableView reloadData];
}

- (void)viewDidAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewDidAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewDidAppear:animated];
    
    if (self.infoTableView.contentSize.height - self.infoTableView.frame.size.height > 0) {
        [self.infoTableView setContentOffset:CGPointMake(0, self.infoTableView.contentSize.height - self.infoTableView.frame.size.height) animated:YES];
    }
}

- (void)initWithContact:(nonnull id<TLOriginator>)contact item:(nonnull Item *)item {
    DDLogVerbose(@"%@ initWithContact: %@", LOG_TAG, contact);
    
    self.contact = contact;
    self.item = item;
    
    self.contactName = self.contact.name;
    if ([(NSObject*) contact class] == [TLGroupMember class]) {
        TLGroupMember *groupMember = (TLGroupMember *)contact;
        if ([groupMember.group isKindOfClass:[TLGroup class]]) {
            self.group = (TLGroup *)groupMember.group;
            [self.infoItemService getGroupMembers:self.group];

            if ([self.item isPeerItem] && [self.groupMembers objectForKey:self.item.peerTwincodeOutboundId]) {
                [self.infoItemService getImageWithGroupMember:[self.groupMembers objectForKey:self.item.peerTwincodeOutboundId] withBlock:^(UIImage *image) {
                    self.contactAvatar = image;
                    [self updateItems];
                }];
            } else {
                [self.infoItemService getImageWithGroup:self.group withBlock:^(UIImage *image) {
                    self.contactAvatar = image;
                    [self updateItems];
                }];
            }
            
            [self.infoItemService getIdentityImageWithGroup:self.group withBlock:^(UIImage *image) {
                self.identityAvatar = image;
                [self updateItems];
            }];

        } else {
            self.contact = groupMember.group;
            self.contactName = self.contact.name;
            [self.infoItemService getGroupMembers:groupMember.group];

            [self.infoItemService getImageWithContact:(TLContact *)self.contact withBlock:^(UIImage *image) {
                self.contactAvatar = image;
                [self updateItems];
            }];
            [self.infoItemService getIdentityImageWithContact:(TLContact *)self.contact withBlock:^(UIImage *image) {
                self.identityAvatar = image;
                [self updateItems];
            }];
        }
    } else if ([contact isGroup]) {
        self.group = (TLGroup *)contact;
        [self.infoItemService getGroupMembers:self.group];

        if ([self.item isPeerItem] && [self.groupMembers objectForKey:self.item.peerTwincodeOutboundId]) {
            [self.infoItemService getImageWithGroupMember:[self.groupMembers objectForKey:self.item.peerTwincodeOutboundId] withBlock:^(UIImage *image) {
                self.contactAvatar = image;
                [self updateItems];
            }];
        } else {
            [self.infoItemService getImageWithGroup:self.group withBlock:^(UIImage *image) {
                self.contactAvatar = image;
                [self updateItems];
            }];
        }
       
        [self.infoItemService getIdentityImageWithGroup:self.group withBlock:^(UIImage *image) {
            self.identityAvatar = image;
            [self updateItems];
        }];
    } else {
        if (contact.peerTwincodeOutbound != nil && ![contact.peerTwincodeOutbound isSigned]) {
            self.canUpdateCopy = NO;
        }
        [self.infoItemService getImageWithContact:(TLContact *)contact withBlock:^(UIImage *image) {
            self.contactAvatar = image;
            [self updateItems];
        }];
        [self.infoItemService getIdentityImageWithContact:(TLContact *)contact withBlock:^(UIImage *image) {
            self.identityAvatar = image;
            [self updateItems];
        }];
    }
    
    [self.infoItemService initWithContact:contact];
    [self updateItems];
}

#pragma mark - SettingsActionDelegate

- (void)switchChangeValue:(SwitchView *)updatedSwitch {
    DDLogVerbose(@"%@ switchChangeValue: %@", LOG_TAG, updatedSwitch);
 
    [self.item setCopyAllowed:updatedSwitch.isOn];
    [self.infoItemService updateDescriptor:self.item.descriptorId allowCopy:updatedSwitch.isOn];
}

#pragma mark - InfoItemServiceDelegate

- (void)onUpdateDescriptor:(TLDescriptor *)descriptor {
    DDLogVerbose(@"%@ onUpdateDescriptor: %@", LOG_TAG, descriptor);
    
    if ([descriptor.descriptorId isEqual:self.item.descriptorId]) {
        [self.item updateTimestampsWithDescriptor:descriptor];
        [self.infoTableView reloadData];
    }
}

- (void)onGetGroupMembers:(nullable NSMutableArray<TLGroupMember *> *)members {
    DDLogVerbose(@"%@ onGetGroupMembers: %@", LOG_TAG, members);
    
    [self.groupMembers removeAllObjects];
    for(TLGroupMember *member in members) {
        [self.groupMembers setObject:member forKey:member.peerTwincodeOutboundId];
    }
        
    if ([self.item isPeerItem] && [self.groupMembers objectForKey:self.item.peerTwincodeOutboundId]) {
        [self.infoItemService getImageWithGroupMember:[self.groupMembers objectForKey:self.item.peerTwincodeOutboundId] withBlock:^(UIImage *image) {
            self.contactAvatar = image;
            [self updateItems];
        }];
    } else {
        [self updateItems];
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    Item *item = [self.items objectAtIndex:indexPath.row];
    
    if (item.type == ItemTypeInfoFile) {
        return UITableViewAutomaticDimension;
    }
    
    return Design.SETTING_CELL_HEIGHT;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);

    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    Item *item = [self.items objectAtIndex:indexPath.row];
    
    self.item.replyAllowed = NO;
    switch (item.type) {
        case ItemTypeInfoDate: {
            InfoDateItem *infoDateItem = (InfoDateItem *)item;
            InfoDateItemCell *infoDateItemCell = (InfoDateItemCell *)[self.infoTableView dequeueReusableCellWithIdentifier:INFO_DATE_ITEM_CELL_IDENTIFIER forIndexPath:indexPath];
            [infoDateItemCell bindWithItem:self.item infoDateItem:infoDateItem];
            [infoDateItemCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [infoDateItemCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [self applyContainerPositionForCell:infoDateItemCell atRow:indexPath.row];
            return infoDateItemCell;
        }
            
        case ItemTypeInfoDeleted:
        case ItemTypeInfoEphemeral: {
            InfoIconItemCell *infoIconItemCell = (InfoIconItemCell *)[self.infoTableView dequeueReusableCellWithIdentifier:INFO_ICON_ITEM_CELL_IDENTIFIER forIndexPath:indexPath];
            [infoIconItemCell bindWithItem:self.item infoItemType:item.type == ItemTypeInfoDeleted ? InfoItemTypeDeleted : InfoItemTypeEphemeral];
            [infoIconItemCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [infoIconItemCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [self applyContainerPositionForCell:infoIconItemCell atRow:indexPath.row];
            return infoIconItemCell;
        }
            
        case ItemTypeInfoCopy: {
            
            if (self.canUpdateCopy && (self.item.type == ItemTypeMessage || self.item.type == ItemTypeImage || self.item.type == ItemTypeVideo || self.item.type == ItemTypeAudio || self.item.type == ItemTypeFile || self.item.type == ItemTypeLink)) {
                SettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_CELL_IDENTIFIER];
                if (!cell) {
                    cell = [[SettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_CELL_IDENTIFIER];
                }
                
                cell.settingsActionDelegate = self;
                [cell bindWithTitle:TwinmeLocalizedString(@"conversation_view_send_menu_allow_copy", nil) subTitle:nil  icon:self.item.copyAllowed ? [UIImage imageNamed:@"SendOptionCopyAllowedIcon"]:[UIImage imageNamed:@"SendOptionCopyIcon"] stateSwitch:self.item.copyAllowed tagSwitch:0 hiddenSwitch:NO disableSwitch:NO backgroundColor:Design.WHITE_COLOR hiddenSeparator:NO];
                [cell updateMargins:DESIGN_LEADING_DEFAULT_VALUE * Design.WIDTH_RATIO];
                [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
                [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
                [self applyContainerPositionForCell:cell atRow:indexPath.row];
                
                return cell;
            } else {
                CopyItemCell *copyItemCell = (CopyItemCell *)[self.infoTableView dequeueReusableCellWithIdentifier:COPY_ITEM_CELL_IDENTIFIER forIndexPath:indexPath];
                [copyItemCell bindWithItem:self.item];
                [copyItemCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
                [copyItemCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
                [self applyContainerPositionForCell:copyItemCell atRow:indexPath.row];
                return copyItemCell;
            }
        }
            
        case ItemTypeInfoFile: {
            InfoFileItemCell *infoFileItemCell = (InfoFileItemCell *)[self.infoTableView dequeueReusableCellWithIdentifier:INFO_FILE_ITEM_CELL_IDENTIFIER forIndexPath:indexPath];
            [infoFileItemCell bindWithItem:self.item originator:self.contact];
            [infoFileItemCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [infoFileItemCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [self applyContainerPositionForCell:infoFileItemCell atRow:indexPath.row];
            return infoFileItemCell;
        }
            
        case ItemTypeInfoAnnotation: {
            AnnotationInfoCell *annotationInfoCell = [tableView dequeueReusableCellWithIdentifier:ANNOTATION_INFO_CELL_IDENTIFIER];
            if (!annotationInfoCell) {
                annotationInfoCell = [[AnnotationInfoCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:ANNOTATION_INFO_CELL_IDENTIFIER];
            }
            
            InfoAnnotationItem *infoAnnotationItem = (InfoAnnotationItem *)item;
            
            BOOL hideSeparator = NO;
            if (indexPath.row + 1 != self.items.count) {
                Item *nextItem = [self.items objectAtIndex:indexPath.row + 1];
                hideSeparator = nextItem.type != item.type;
            } else if (indexPath.row + 1 == self.items.count) {
                hideSeparator = YES;
            }
            
            [annotationInfoCell bindWithAnnotation:infoAnnotationItem.annotation hideSeparator:hideSeparator backgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR nameColor:Design.FONT_COLOR_DEFAULT];
            [annotationInfoCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [annotationInfoCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [self applyContainerPositionForCell:annotationInfoCell atRow:indexPath.row];
            return annotationInfoCell;
        }
            
        case ItemTypeInfoSection: {
            SubSectionCell *cell = [tableView dequeueReusableCellWithIdentifier:SUBSECTION_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[SubSectionCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SUBSECTION_CELL_IDENTIFIER];
            }
            
            InfoSectionItem *infoSectionItem = (InfoSectionItem *)item;

            [cell bindWithTitle:infoSectionItem.title.uppercaseString hideSeparator:YES];
            
            return cell;
        }
            
        default:
            break;
    }
    
    return [[UITableViewCell alloc]init];
}

#pragma mark - Private methods

- (BOOL)isRoundedCell:(Item *)item {
    DDLogVerbose(@"%@ isRoundedCell: %@", LOG_TAG, item);

    switch (item.type) {
        case ItemTypeInfoDate:
        case ItemTypeInfoCopy:
        case ItemTypeInfoFile:
        case ItemTypeInfoAnnotation:
        case ItemTypeInfoEphemeral:
        case ItemTypeInfoDeleted:
            return YES;

        default:
            return NO;
    }
}

- (void)applyContainerPositionForCell:(AbstractTableViewCell *)cell atRow:(NSInteger)row {
    DDLogVerbose(@"%@ applyContainerPositionForCell: %@ atRow: %ld", LOG_TAG, cell, (long)row);

    NSInteger firstRow = row;
    while (firstRow > 0 && [self isRoundedCell:[self.items objectAtIndex:firstRow - 1]]) {
        firstRow--;
    }

    NSInteger lastRow = row;
    while (lastRow + 1 < self.items.count && [self isRoundedCell:[self.items objectAtIndex:lastRow + 1]]) {
        lastRow++;
    }

    [cell applyContainerPositionForRow:row firstRow:firstRow lastRow:lastRow];
}

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
        
    [self setNavigationTitle:TwinmeLocalizedString(@"conversation_view_menu_item_view_info_title", nil)];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"ActionClose"] style:UIBarButtonItemStylePlain target:self action:@selector(handleCloseTap:)];
    
    self.infoTableView.delegate = self;
    self.infoTableView.dataSource = self;
    [self.infoTableView setBackgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR];
    self.infoTableView.rowHeight = UITableViewAutomaticDimension;
    self.infoTableView.estimatedRowHeight = Design.SETTING_CELL_HEIGHT;
    self.infoTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.infoTableView registerNib:[UINib nibWithNibName:@"InfoDateItemCell" bundle:nil] forCellReuseIdentifier:INFO_DATE_ITEM_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"InfoIconItemCell" bundle:nil] forCellReuseIdentifier:INFO_ICON_ITEM_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"CopyItemCell" bundle:nil] forCellReuseIdentifier:COPY_ITEM_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"InfoFileItemCell" bundle:nil] forCellReuseIdentifier:INFO_FILE_ITEM_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"AnnotationInfoCell" bundle:nil] forCellReuseIdentifier:ANNOTATION_INFO_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"SubSectionCell" bundle:nil] forCellReuseIdentifier:SUBSECTION_CELL_IDENTIFIER];
    [self.infoTableView registerNib:[UINib nibWithNibName:@"SettingsItemCell" bundle:nil] forCellReuseIdentifier:SETTINGS_CELL_IDENTIFIER];
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    if (self.infoItemService) {
        [self.infoItemService dispose];
        self.infoItemService = nil;
    }
}

- (void)handleCloseTap:(UIBarButtonItem *)sender {
    DDLogVerbose(@"%@ handleCloseTap: %@", LOG_TAG, sender);

    [self dismissViewControllerAnimated:YES completion:^{
        [self finish];
    }];
}

- (void)updateItems {
    DDLogVerbose(@"%@ updateItems", LOG_TAG);
    
    if (self.item && self.contactAvatar && self.identityAvatar && self.items.count == 0 && (!self.group || (self.group && self.groupMembers.count > 0))) {
        [self.items removeAllObjects];
        
        switch (self.item.type) {
            case ItemTypeImage:
            case ItemTypePeerImage:
            case ItemTypeVideo:
            case ItemTypePeerVideo:
                [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"navigation_view_settings", nil)]];
                [self.items addObject:[[InfoCopyItem alloc] init]];
                [self.items addObject:[[InfoFileItem alloc] init]];
                break;
                
            default:
                break;
        }
        
        if (self.item.peerDeletedTimestamp > 0) {
            [self.items addObject:[[InfoDeletedItem alloc] init]];
        }
        
        if ([self.item isEphemeralItem] && self.item.readTimestamp > 0) {
            [self.items addObject:[[InfoEphemeralItem alloc] init]];
        }
        
        NSUInteger annotationStart = self.items.count > 0 ? self.items.count : 0;
        
        if (self.item.type != ItemTypeCall && self.item.type != ItemTypePeerCall) {
            
            if (!self.group) {
                if (self.item.readTimestamp > 0) {
                    [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_seen", nil)]];
                    [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeSeen name:self.item.isPeerItem ? self.contact.identityName : self.contact.name image:self.item.isPeerItem ? self.identityAvatar : self.contactAvatar]];
                }
                
                if (self.item.receivedTimestamp > 0) {
                    [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_received", nil)]];
                    [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeReceived name:self.item.isPeerItem ? self.contact.identityName : self.contact.name image:self.item.isPeerItem ? self.identityAvatar : self.contactAvatar]];
                }
                
                if ([self.item isEditedtem]) {
                    [self.items addObject:[[InfoSectionItem alloc] initWithTitle:[NSString stringWithFormat:@"%@ :", TwinmeLocalizedString(@"info_item_view_updated", nil)]]];
                    [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeUpdated name:self.item.isPeerItem ? self.contact.name : self.contact.identityName image:self.item.isPeerItem ? self.contactAvatar : self.identityAvatar]];
                }
            } else {
                if ([self.item isPeerItem]) {
                    TLGroupMember *member = [self.groupMembers objectForKey:self.item.peerTwincodeOutboundId];
                    NSString *memberName = member ? member.name : @"";

                    if (self.item.readTimestamp > 0) {
                        [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_seen", nil)]];
                        [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeSeen name:self.group.identityName image:self.identityAvatar]];
                    }
                    
                    if (self.item.receivedTimestamp > 0) {
                        [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_received", nil)]];
                        [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeReceived name:self.group.identityName image:self.identityAvatar]];
                    }
                    
                    if ([self.item isEditedtem]) {
                        [self.items addObject:[[InfoSectionItem alloc] initWithTitle:[NSString stringWithFormat:@"%@ :", TwinmeLocalizedString(@"info_item_view_updated", nil)]]];
                        [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeUpdated name:memberName image:self.contactAvatar]];
                    }
                } else {
                    if ([self.item isEditedtem]) {
                        [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_updated", nil)]];
                        [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeUpdated name:self.group.identityName image:self.identityAvatar]];
                    }
                }
            }
            
            [self.items addObject:[[InfoSectionItem alloc] initWithTitle:TwinmeLocalizedString(@"info_item_view_sent", nil)]];
            
            if (!self.group) {
                [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeSent name:self.item.isPeerItem ? self.contact.name : self.contact.identityName image:self.item.isPeerItem ? self.contactAvatar : self.identityAvatar]];
            } else {
                if ([self.item isPeerItem]) {
                    TLGroupMember *member = [self.groupMembers objectForKey:self.item.peerTwincodeOutboundId];
                    NSString *memberName = member ? member.name : @"";
                    [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeSent name:memberName image:self.contactAvatar]];
                } else {
                    [self.items addObject:[[InfoDateItem alloc] initWithType:InfoItemTypeSent name:self.group.identityName image:self.identityAvatar]];
                }
            }
        }
        
        [self updateAnnotations:annotationStart];
    }
}

- (void)updateAnnotations:(NSUInteger)startIndex {
    DDLogVerbose(@"%@ updateAnnotations", LOG_TAG);

    [self.infoItemService listAnnotationsWithDescriptorId:self.item.descriptorId withBlock:^(NSDictionary<NSUUID *, NSArray<TLDescriptorAnnotationPair *> *>* annotations) {
        // This code block is run by TwinlifeExecutor, so we can call the blocking getImageWithTwincode() variant.
        NSMutableArray<UIAnnotation *> *uiAnnotationList = [[NSMutableArray alloc] initWithCapacity:annotations.count];
        
        for (NSUUID *uuid in annotations.allKeys) {
            NSArray<TLDescriptorAnnotationPair *> *descriptorAnnotations = [annotations objectForKey:uuid];
            
            for (TLDescriptorAnnotationPair *descriptorAnnotation in descriptorAnnotations) {
                if (descriptorAnnotation.annotation.type == TLDescriptorAnnotationTypeLike) {
                    UIReaction *uiReaction = [[UIReaction alloc]initWithDescriptorAnnotationValue:descriptorAnnotation.annotation.value];
                    NSString *name = descriptorAnnotation.twincodeOutbound.name;
                    UIImage *avatar = [self.infoItemService getImageWithTwincode:descriptorAnnotation.twincodeOutbound];
                    
                    UIAnnotation *uiAnnotation = [[UIAnnotation alloc]initWithType:TLDescriptorAnnotationTypeLike reaction:uiReaction name:name avatar:avatar value:-1];
                    [uiAnnotationList addObject:uiAnnotation];
                } else if (descriptorAnnotation.annotation.type == TLDescriptorAnnotationTypeReceived || descriptorAnnotation.annotation.type == TLDescriptorAnnotationTypeRead || descriptorAnnotation.annotation.type == TLDescriptorAnnotationTypeError) {
                    NSString *name = descriptorAnnotation.twincodeOutbound.name;
                    UIImage *avatar = [self.infoItemService getImageWithTwincode:descriptorAnnotation.twincodeOutbound];
                    
                    UIAnnotation *uiAnnotation = [[UIAnnotation alloc]initWithType:descriptorAnnotation.annotation.type reaction:nil name:name avatar:avatar value:descriptorAnnotation.annotation.value];
                    [uiAnnotationList addObject:uiAnnotation];
                }
            }
        }
        
        NSArray<UIAnnotation *> *sortedAnnotations = [uiAnnotationList sortedArrayUsingDescriptors:@[
            [NSSortDescriptor sortDescriptorWithKey:@"orderPriority" ascending:YES]
        ]];
        
        dispatch_async(dispatch_get_main_queue(), ^{
            
            NSMutableArray *uiAnnotations = [[NSMutableArray alloc] init];
            for (int i = 0; i < sortedAnnotations.count; i++) {
                UIAnnotation *uiAnnotation = [sortedAnnotations objectAtIndex:i];
                
                if (i == 0 || uiAnnotation.annotationType != [sortedAnnotations objectAtIndex:i-1].annotationType) {
                    NSString *title = @"";
                 
                    TLDescriptorAnnotationType annotationType = uiAnnotation.annotationType;
                    if (annotationType == TLDescriptorAnnotationTypeLike) {
                        title = TwinmeLocalizedString(@"info_item_view_reactions", nil);
                    } else if (annotationType == TLDescriptorAnnotationTypeReceived) {
                        title = TwinmeLocalizedString(@"info_item_view_received", nil);
                    } else if (annotationType == TLDescriptorAnnotationTypeRead) {
                        title = TwinmeLocalizedString(@"info_item_view_seen", nil);
                    } else if (annotationType == TLDescriptorAnnotationTypeError) {
                        title = TwinmeLocalizedString(@"info_item_view_not_delivered", nil);
                    }
                                        
                    [uiAnnotations addObject:[[InfoSectionItem alloc] initWithTitle:title]];
                }
                
                [uiAnnotations addObject:[[InfoAnnotationItem alloc] initWithAnnotation:uiAnnotation]];
            }
            
            if (uiAnnotations.count > 0) {
                NSIndexSet *indexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(startIndex, uiAnnotations.count)];
                [self.items insertObjects:uiAnnotations atIndexes:indexes];
            }
            
            [self.infoTableView reloadData];
        });
    }];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    [self.infoTableView setBackgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR];
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.infoTableView reloadData];
}

@end
