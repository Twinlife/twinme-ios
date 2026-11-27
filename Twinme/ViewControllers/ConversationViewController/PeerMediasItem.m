/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "PeerMediasItem.h"

//
// Implementation: PeerMediasItem
//

@implementation PeerMediasItem

- (instancetype)initWithMediasItems:(NSArray *)items {
    
    Item *item = [items firstObject];
    self = [super initWithType:ItemTypePeerMedias descriptorId:item.descriptorId timestamp:item.createdTimestamp];
    
    if (self) {
        self.items = items;
        self.copyAllowed = YES;
    }
    return self;
}


#pragma mark - Item

- (BOOL)isPeerItem {
    
    return YES;
}

- (NSUUID *)peerTwincodeOutboundId {
    
    return [[self.items firstObject] peerTwincodeOutboundId];
}

- (BOOL)isSamePeer:(Item *)item {
    
    return [self.peerTwincodeOutboundId isEqual:item.peerTwincodeOutboundId];
}

- (int64_t)timestamp {
    
    return self.createdTimestamp;
}

- (BOOL)isAvailableItem {
    
    for (Item *item in self.items) {
        
        if (![item isAvailableItem]) {
            return NO;
        }
    }
    
    return YES;
}

#pragma mark - NSObject

- (NSString *)description {
    
    NSMutableString* string = [NSMutableString stringWithCapacity:1024];
    [string appendString:@"PeerMediasItem\n"];
    [self appendTo:string];
    return string;
}

@end
