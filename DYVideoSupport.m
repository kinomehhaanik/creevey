//This work is licensed under the Creative Commons
//Attribution-NonCommercial-ShareAlike License. To view a copy of this
//license, visit http://creativecommons.org/licenses/by-nc-sa/2.0/ or send
//a letter to Creative Commons, 559 Nathan Abbott Way, Stanford,
//California 94305, USA.

@import AVFoundation;
@import UniformTypeIdentifiers;
#import "DYVideoSupport.h"

static NSDictionary<NSString *, NSString *> *VideoTypes(void) {
	static NSDictionary *types;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		NSMutableDictionary *d = [NSMutableDictionary dictionary];
		NSSet *imageExts;
		{
			NSMutableSet *s = [NSMutableSet set];
			for (NSString *identifier in NSImage.imageUnfilteredTypes) {
				NSArray *exts = [UTType typeWithIdentifier:identifier].tags[UTTagClassFilenameExtension];
				if (exts) [s addObjectsFromArray:exts];
			}
			imageExts = s;
		}
		for (AVFileType identifier in AVURLAsset.audiovisualTypes) {
			UTType *t = [UTType typeWithIdentifier:identifier];
			if (![t conformsToType:UTTypeMovie]) continue; // skip audio-only formats
			for (NSString *ext in t.tags[UTTagClassFilenameExtension]) {
				NSString *x = ext.lowercaseString;
				if ([imageExts containsObject:x]) continue;
				NSString *desc = t.localizedDescription ?: x;
				NSString *old = d[x];
				d[x] = (old && ![old isEqualToString:desc]) ? [old stringByAppendingFormat:@" / %@", desc] : desc;
			}
		}
		types = [d copy];
	});
	return types;
}

BOOL IsVideo(NSString *x) {
	return x.length && VideoTypes()[x] != nil;
}

NSArray<NSString *> *DYVideoFileExtensions(void) {
	return VideoTypes().allKeys;
}

NSDictionary<NSString *, NSString *> *DYVideoFileTypeDescriptions(void) {
	return VideoTypes();
}

static AVAssetTrack *VideoTrack(AVURLAsset *asset) {
	return [asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
}

static CGSize DisplaySize(AVAssetTrack *track) {
	CGSize s = CGSizeApplyAffineTransform(track.naturalSize, track.preferredTransform);
	return CGSizeMake(round(fabs(s.width)), round(fabs(s.height)));
}

CGImageRef DYCreateVideoPosterImage(NSString *path, CGSize maxPixelSize, CGSize *outNaturalSize) {
	AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path isDirectory:NO] options:nil];
	AVAssetTrack *track = VideoTrack(asset);
	if (track == nil) return NULL;
	if (outNaturalSize) *outNaturalSize = DisplaySize(track);

	AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
	gen.appliesPreferredTrackTransform = YES;
	if (maxPixelSize.width > 0 && maxPixelSize.height > 0)
		gen.maximumSize = maxPixelSize;
	// nearest keyframe is good enough and much faster
	gen.requestedTimeToleranceBefore = kCMTimePositiveInfinity;
	gen.requestedTimeToleranceAfter = kCMTimePositiveInfinity;

	// the very first frame is often black, so take one a little later
	Float64 duration = CMTimeGetSeconds(asset.duration);
	Float64 t = (isfinite(duration) && duration > 0) ? MIN(1.0, duration/2) : 0;
	CGImageRef img = [gen copyCGImageAtTime:CMTimeMakeWithSeconds(t, 600) actualTime:NULL error:NULL];
	if (img == NULL && t > 0)
		img = [gen copyCGImageAtTime:kCMTimeZero actualTime:NULL error:NULL];
	return img;
}

CGImageRef DYCreateImageWithPlayBadge(CGImageRef img) {
	size_t w = CGImageGetWidth(img), h = CGImageGetHeight(img);
	if (w == 0 || h == 0) return NULL;
	CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
	CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, 8, 0, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
	CGColorSpaceRelease(cs);
	if (ctx == NULL) return NULL;
	CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), img);

	CGFloat d = MAX(MIN(w, h) * 0.35, 12);
	CGRect circle = CGRectMake((w-d)/2, (h-d)/2, d, d);
	CGContextSetRGBFillColor(ctx, 0, 0, 0, 0.55);
	CGContextFillEllipseInRect(ctx, circle);
	CGContextSetRGBStrokeColor(ctx, 1, 1, 1, 0.9);
	CGContextSetLineWidth(ctx, MAX(d/20, 1));
	CGContextStrokeEllipseInRect(ctx, CGRectInset(circle, d/40, d/40));

	CGFloat tri = d * 0.42, cx = CGRectGetMidX(circle) + tri*0.1, cy = CGRectGetMidY(circle);
	CGContextSetRGBFillColor(ctx, 1, 1, 1, 0.95);
	CGContextMoveToPoint(ctx, cx - tri/2, cy - tri/2);
	CGContextAddLineToPoint(ctx, cx - tri/2, cy + tri/2);
	CGContextAddLineToPoint(ctx, cx + tri/2, cy);
	CGContextClosePath(ctx);
	CGContextFillPath(ctx);

	CGImageRef result = CGBitmapContextCreateImage(ctx);
	CGContextRelease(ctx);
	return result;
}

#pragma mark location

// ISO 6709 strings look like "+59.4370+024.7536+012.345/" (decimal degrees)
static BOOL ParseISO6709(NSString *s, double *lat, double *lon) {
	if (s.length == 0) return NO;
	double a, b;
	if (sscanf(s.UTF8String, "%lf%lf", &a, &b) != 2) return NO;
	if (fabs(a) > 90 || fabs(b) > 180) return NO;
	*lat = a;
	*lon = b;
	return YES;
}

static BOOL VideoLocation(NSString *path, double *lat, double *lon) {
	AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path isDirectory:NO] options:nil];
	NSArray<AVMetadataItem *> *items = [asset.metadata arrayByAddingObjectsFromArray:asset.commonMetadata];
	for (AVMetadataItem *item in items) {
		if ([item.identifier isEqualToString:AVMetadataIdentifierQuickTimeMetadataLocationISO6709]
			|| [item.identifier isEqualToString:AVMetadataIdentifierQuickTimeUserDataLocationISO6709]
			|| [item.commonKey isEqualToString:AVMetadataCommonKeyLocation]) {
			if (ParseISO6709(item.stringValue, lat, lon))
				return YES;
		}
	}
	return NO;
}

static BOOL ImageLocation(NSString *path, double *lat, double *lon) {
	CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:path isDirectory:NO], NULL);
	if (src == NULL) return NO;
	NSDictionary *props = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(src, CGImageSourceGetPrimaryImageIndex(src), NULL));
	CFRelease(src);
	NSDictionary *gps = props[(__bridge NSString *)kCGImagePropertyGPSDictionary];
	NSNumber *la = gps[(__bridge NSString *)kCGImagePropertyGPSLatitude];
	NSNumber *lo = gps[(__bridge NSString *)kCGImagePropertyGPSLongitude];
	if (![la isKindOfClass:NSNumber.class] || ![lo isKindOfClass:NSNumber.class]) return NO;
	double a = la.doubleValue, b = lo.doubleValue;
	NSString *laRef = gps[(__bridge NSString *)kCGImagePropertyGPSLatitudeRef];
	NSString *loRef = gps[(__bridge NSString *)kCGImagePropertyGPSLongitudeRef];
	if ([laRef isKindOfClass:NSString.class] && [laRef.uppercaseString hasPrefix:@"S"]) a = -fabs(a);
	if ([loRef isKindOfClass:NSString.class] && [loRef.uppercaseString hasPrefix:@"W"]) b = -fabs(b);
	if (fabs(a) > 90 || fabs(b) > 180) return NO;
	*lat = a;
	*lon = b;
	return YES;
}

BOOL DYLocationForFile(NSString *path, double *latitude, double *longitude) {
	double a = 0, b = 0;
	BOOL found = IsVideo(path.pathExtension.lowercaseString) ? VideoLocation(path, &a, &b) : ImageLocation(path, &a, &b);
	if (!found || (a == 0 && b == 0)) return NO; // some cameras write 0,0 when they have no fix
	*latitude = a;
	*longitude = b;
	return YES;
}

#pragma mark info

static NSString *CodecName(AVAssetTrack *track) {
	CMFormatDescriptionRef fd = (__bridge CMFormatDescriptionRef)track.formatDescriptions.firstObject;
	if (fd == NULL) return nil;
	FourCharCode c = CMFormatDescriptionGetMediaSubType(fd);
	switch (c) {
		case 'avc1': case 'avc3': return @"H.264";
		case 'hvc1': case 'hev1': return @"HEVC (H.265)";
		case 'av01': return @"AV1";
		case 'vp09': return @"VP9";
		case 'mp4v': return @"MPEG-4";
		case 'jpeg': return @"Motion JPEG";
		case 'apcn': case 'apch': case 'apcs': case 'apco': case 'ap4h': case 'ap4x': return @"ProRes";
		default: {
			char s[5] = {(char)(c>>24), (char)(c>>16), (char)(c>>8), (char)c, 0};
			return [NSString stringWithFormat:@"'%s'", s];
		}
	}
}

static NSString *FormatDuration(Float64 secs) {
	if (!isfinite(secs) || secs < 0) return nil;
	long t = lround(secs);
	if (t >= 3600)
		return [NSString stringWithFormat:@"%ld:%02ld:%02ld", t/3600, (t/60)%60, t%60];
	return [NSString stringWithFormat:@"%ld:%02ld", t/60, t%60];
}

NSString *DYVideoInfoString(NSString *path) {
	AVURLAsset *asset = [AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:path isDirectory:NO] options:nil];
	NSMutableString *s = [NSMutableString string];
	NSString *dur = FormatDuration(CMTimeGetSeconds(asset.duration));
	if (dur) [s appendFormat:@"\t%@:\t%@\n", NSLocalizedString(@"Duration", @""), dur];
	AVAssetTrack *track = VideoTrack(asset);
	if (track) {
		NSString *codec = CodecName(track);
		if (codec) [s appendFormat:@"\t%@:\t%@\n", NSLocalizedString(@"Video codec", @""), codec];
		if (track.nominalFrameRate > 0)
			[s appendFormat:@"\t%@:\t%.3g fps\n", NSLocalizedString(@"Frame rate", @""), track.nominalFrameRate];
	}
	AVAssetTrack *audio = [asset tracksWithMediaType:AVMediaTypeAudio].firstObject;
	[s appendFormat:@"\t%@:\t%@\n", NSLocalizedString(@"Audio", @""), audio ? NSLocalizedString(@"yes", @"") : NSLocalizedString(@"no", @"")];
	AVMetadataItem *created = asset.creationDate;
	if (created) {
		NSDate *date = created.dateValue;
		NSString *str = date ? [NSDateFormatter localizedStringFromDate:date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterMediumStyle] : created.stringValue;
		if (str) [s appendFormat:@"\t%@:\t%@\n", NSLocalizedString(@"Created", @""), str];
	}
	double lat, lon;
	if (DYLocationForFile(path, &lat, &lon))
		[s appendFormat:@"\t%@:\t%.6f, %.6f\n", NSLocalizedString(@"Location", @""), lat, lon];
	return s.length ? s : nil;
}
