/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "MediasItem.h"

//
// Implementation: MediasItem
//

@implementation MediasItem

- (instancetype)initWithMediasItems:(NSArray *)items {
    
    Item *item = [items firstObject];
    self = [super initWithType:ItemTypeMedias descriptorId:item.descriptorId timestamp:item.createdTimestamp];
    
    if (self) {
        self.items = items;
        self.copyAllowed = YES;
    }
    return self;
}


#pragma mark - Item

- (BOOL)isPeerItem {
    
    return NO;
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
    [string appendString:@"MediasItem\n"];
    [self appendTo:string];
    return string;
}

@end
