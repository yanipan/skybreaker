// The iOS Simulator SDK has no MetalFX.framework. libgodot.a (device slice) references
// two MetalFX classes from its Metal driver. The game runs on GL Compatibility so they are never used.
#import <Foundation/Foundation.h>
@interface MTLFXSpatialScalerDescriptor : NSObject
@end
@implementation MTLFXSpatialScalerDescriptor
@end
@interface MTLFXTemporalScalerDescriptor : NSObject
@end
@implementation MTLFXTemporalScalerDescriptor
@end
