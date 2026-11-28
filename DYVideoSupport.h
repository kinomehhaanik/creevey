//This work is licensed under the Creative Commons
//Attribution-NonCommercial-ShareAlike License. To view a copy of this
//license, visit http://creativecommons.org/licenses/by-nc-sa/2.0/ or send
//a letter to Creative Commons, 559 Nathan Abbott Way, Stanford,
//California 94305, USA.

// Fork additions: video files and GPS location lookup.

@import Cocoa;
NS_ASSUME_NONNULL_BEGIN

// x is a lowercase path extension
BOOL IsVideo(NSString *x);

// lowercase extensions of movie formats AVFoundation can play
NSArray<NSString *> *DYVideoFileExtensions(void);
// extension -> localized type description
NSDictionary<NSString *, NSString *> *DYVideoFileTypeDescriptions(void);

// Returns a frame from near the start of the video (+1 retained), or NULL.
// Pass CGSizeZero as maxPixelSize for full size. outNaturalSize gets the
// displayed (rotation-corrected) size of the video track.
CGImageRef _Nullable DYCreateVideoPosterImage(NSString *path, CGSize maxPixelSize, CGSize * _Nullable outNaturalSize) CF_RETURNS_RETAINED;

// Draws a "play" badge in the middle of the image (+1 retained), or NULL.
CGImageRef _Nullable DYCreateImageWithPlayBadge(CGImageRef img) CF_RETURNS_RETAINED;

// Reads GPS coordinates from image EXIF or video (ISO 6709) metadata.
// Returns NO if the file has no location.
BOOL DYLocationForFile(NSString *path, double *latitude, double *longitude);

// Duration, codec, frame size, frame rate, creation date and location,
// formatted like the EXIF lines ("\tLabel:\tValue\n").
NSString * _Nullable DYVideoInfoString(NSString *path);

NS_ASSUME_NONNULL_END
