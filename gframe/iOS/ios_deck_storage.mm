#import <Foundation/Foundation.h>
#include "ios_deck_storage.h"

namespace porting {
namespace ios {
namespace {
NSString* nativePath(const std::string& value) {
	return [[[NSString alloc] initWithBytes:value.data() length:value.size()
		encoding:NSUTF8StringEncoding] autorelease];
}

bool fail(std::string& message, NSError* error) {
	message = error ? error.localizedDescription.UTF8String : "Invalid deck file path";
	return false;
}

bool makeWritable(NSFileManager* manager, NSString* path, bool directory, NSError** error) {
	const auto attributes = [manager attributesOfItemAtPath:path error:error];
	if(!attributes)
		return false;
	// Do not change the target of a symbolic link or an unexpected directory.
	const auto expectedType = directory ? NSFileTypeDirectory : NSFileTypeRegular;
	if(![attributes[NSFileType] isEqual:expectedType])
		return false;
	const auto mode = [attributes[NSFilePosixPermissions] unsignedIntegerValue];
	if(![manager setAttributes:@{NSFileImmutable: @NO, NSFileAppendOnly: @NO}
		ofItemAtPath:path error:error])
		return false;
	return [manager setAttributes:@{NSFilePosixPermissions: @(mode | (directory ? 0700 : 0600))}
		ofItemAtPath:path error:error];
}
}

bool removeDeckFile(const std::string& directory, const std::string& name, std::string& message) {
	@autoreleasepool {
		message.clear();
		NSString* folder = nativePath(directory);
		NSString* basename = nativePath(name);
		if(!folder.isAbsolutePath || !basename.length || [basename isEqual:@"."] || [basename isEqual:@".."]
				|| [basename rangeOfString:@"/"].location != NSNotFound
				|| [basename rangeOfString:@"\\"].location != NSNotFound
				|| name.find('\0') != std::string::npos)
			return fail(message, nil);
		NSString* path = [folder stringByAppendingPathComponent:[basename stringByAppendingString:@".ydk"]];
		NSFileManager* manager = [NSFileManager defaultManager];
		NSError* error = nil;
		NSDictionary* attributes = [manager attributesOfItemAtPath:path error:&error];
		if(!attributes) {
			// A stale list entry can be removed when the file is already absent.
			if([error.domain isEqual:NSCocoaErrorDomain]
					&& (error.code == NSFileNoSuchFileError || error.code == NSFileReadNoSuchFileError))
				return true;
			return fail(message, error);
		}
		if(![attributes[NSFileType] isEqual:NSFileTypeRegular]
				&& ![attributes[NSFileType] isEqual:NSFileTypeSymbolicLink]) {
			message = "The selected deck is not a file";
			return false;
		}
		if([manager removeItemAtPath:path error:&error])
			return true;
		// Copied bundle files can retain locked/read-only attributes. Only repair
		// the selected file and its known deck directory after a permission error.
		if([error.domain isEqual:NSCocoaErrorDomain] && error.code == NSFileWriteNoPermissionError) {
			if(!makeWritable(manager, folder, true, &error))
				return fail(message, error);
			if([attributes[NSFileType] isEqual:NSFileTypeRegular]
					&& !makeWritable(manager, path, false, &error))
				return fail(message, error);
			if([manager removeItemAtPath:path error:&error])
				return true;
		}
		return fail(message, error);
	}
}

bool seedBundledDecks(const std::string& resources, const std::string& documents,
		bool existingInstall, std::string& message) {
	@autoreleasepool {
		message.clear();
		NSFileManager* manager = [NSFileManager defaultManager];
		NSString* destination = nativePath(documents);
		NSString* source = [nativePath(resources) stringByAppendingPathComponent:@"deck"];
		NSString* deck = [destination stringByAppendingPathComponent:@"deck"];
		NSString* marker = [destination stringByAppendingPathComponent:@".edopro-decks-initialized"];
		if([manager fileExistsAtPath:marker])
			return true;
		NSError* error = nil;
		// Older versions had no marker. An existing deck folder is authoritative:
		// preserve it, including any starter decks the user already removed.
		const bool preserve = existingInstall && [manager fileExistsAtPath:deck];
		if(!preserve) {
			if(![manager createDirectoryAtPath:deck withIntermediateDirectories:YES
				attributes:@{NSFilePosixPermissions: @0700} error:&error])
				return fail(message, error);
			NSArray* files = [manager contentsOfDirectoryAtPath:source error:&error];
			if(!files)
				return fail(message, error);
			for(NSString* filename in files) {
				if(![filename.pathExtension.lowercaseString isEqual:@"ydk"])
					continue;
				NSString* input = [source stringByAppendingPathComponent:filename];
				NSString* output = [deck stringByAppendingPathComponent:filename];
				if([manager fileExistsAtPath:output])
					continue;
				if(![manager copyItemAtPath:input toPath:output error:&error]
						|| !makeWritable(manager, output, false, &error))
					return fail(message, error);
			}
		}
		return [@"1\n" writeToFile:marker atomically:YES encoding:NSUTF8StringEncoding error:&error]
			|| fail(message, error);
	}
}

}
}
