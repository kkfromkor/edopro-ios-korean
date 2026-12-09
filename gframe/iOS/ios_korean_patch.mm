#import <Foundation/Foundation.h>
#include "ios_korean_patch.h"

namespace porting {
namespace ios {
namespace {
bool fail(std::string& error, NSString* message, NSError* cause = nil) {
	error = [[NSString stringWithFormat:@"%@: %@", message, cause ? cause.localizedDescription : @"invalid patch data"] UTF8String];
	return false;
}

bool safeFilename(id name) {
	return [name isKindOfClass:[NSString class]] && [name length] > 0
		&& ![name isEqual:@"."] && ![name isEqual:@".."]
		&& [name isEqual:[name lastPathComponent]]
		&& [name rangeOfString:@"/"].location == NSNotFound
		&& [name rangeOfString:@"\\"].location == NSNotFound
		&& ![name isEqual:@"patch-manifest.json"];
}

NSDictionary* readManifest(NSString* path) {
	NSData* data = [NSData dataWithContentsOfFile:path];
	id value = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nullptr] : nil;
	if(![value isKindOfClass:[NSDictionary class]]
		|| ![value[@"revision"] isKindOfClass:[NSString class]] || ![value[@"revision"] length]
		|| ![value[@"files"] isKindOfClass:[NSArray class]] || ![value[@"files"] count])
		return nil;
	for(id name in value[@"files"])
		if(!safeFilename(name))
			return nil;
	return value;
}

bool regularFileOrMissing(NSFileManager* manager, NSString* path) {
	NSDictionary* attributes = [manager attributesOfItemAtPath:path error:nullptr];
	return !attributes || [attributes[NSFileType] isEqual:NSFileTypeRegular];
}
}

bool installKoreanPatch(const std::string& resources, const std::string& documents, std::string& error) {
	@autoreleasepool {
		error.clear();
		auto* manager = [NSFileManager defaultManager];
		NSString* bundle = [NSString stringWithUTF8String:resources.c_str()];
		NSString* root = [[NSString stringWithUTF8String:documents.c_str()] stringByStandardizingPath];
		if(!bundle.isAbsolutePath || !root.isAbsolutePath)
			return fail(error, @"Korean patch requires absolute paths");
		NSString* relative = @"config/languages/Korean";
		NSString* source = [bundle stringByAppendingPathComponent:relative];
		NSString* target = [root stringByAppendingPathComponent:relative];
		NSString* inputManifest = [source stringByAppendingPathComponent:@"patch-manifest.json"];
		if(![manager fileExistsAtPath:inputManifest])
			return true; // Upstream packages without this optional language patch.
		NSDictionary* patch = readManifest(inputManifest);
		if(!patch)
			return fail(error, @"Invalid bundled Korean patch manifest");
		NSString* rootPrefix = [[root stringByResolvingSymlinksInPath] stringByAppendingString:@"/"];
		if(![[target stringByResolvingSymlinksInPath] hasPrefix:rootPrefix])
			return fail(error, @"Korean patch directory escapes Documents");
		NSString* outputManifest = [target stringByAppendingPathComponent:@"patch-manifest.json"];
		NSDictionary* previous = readManifest(outputManifest);
		if(previous && [previous[@"revision"] isEqual:patch[@"revision"]])
			return true; // Preserve later live updates and user edits on relaunch.

		// Validate all inputs before replacing any installed translation.
		NSMutableDictionary* contents = [NSMutableDictionary dictionary];
		for(NSString* name in patch[@"files"]) {
			NSData* data = [NSData dataWithContentsOfFile:[source stringByAppendingPathComponent:name]];
			if(!data || !regularFileOrMissing(manager, [target stringByAppendingPathComponent:name]))
				return fail(error, @"Missing source or non-file Korean patch destination");
			contents[name] = data;
		}
		NSString* userPath = [root stringByAppendingPathComponent:@"config/user_configs.json"];
		if(!regularFileOrMissing(manager, userPath) || !regularFileOrMissing(manager, outputManifest))
			return fail(error, @"Non-file Korean patch configuration");
		NSData* userData = [NSData dataWithContentsOfFile:userPath];
		id user = userData ? [NSJSONSerialization JSONObjectWithData:userData options:NSJSONReadingMutableContainers error:nullptr]
			: [NSMutableDictionary dictionary];
		if(![user isKindOfClass:[NSMutableDictionary class]]
			|| (user[@"repos"] && ![user[@"repos"] isKindOfClass:[NSArray class]])
			|| ![patch[@"repositories"] isKindOfClass:[NSArray class]])
			return fail(error, @"Invalid repository configuration; existing file preserved");
		NSMutableArray* repos = [NSMutableArray arrayWithArray:user[@"repos"] ?: @[]];
		NSMutableArray* languageRepos = [NSMutableArray array];
		for(id expected in patch[@"repositories"]) {
			if(![expected isKindOfClass:[NSDictionary class]] || ![expected[@"url"] isKindOfClass:[NSString class]])
				return fail(error, @"Invalid bundled language repository");
			NSMutableDictionary* updated = [expected mutableCopy];
			for(id existing in [[repos copy] autorelease]) {
				if([existing isKindOfClass:[NSDictionary class]] && [existing[@"url"] isEqual:expected[@"url"]]) {
					// Preserve user-selected update behavior and additional repo options.
					[updated addEntriesFromDictionary:existing];
					[repos removeObject:existing];
				}
			}
			// Keep language databases out of the gameplay database loader.
			for(NSString* key in @[@"repo_path", @"data_path", @"is_language", @"language"])
				updated[key] = expected[key];
			[languageRepos addObject:updated];
			[updated release];
		}
		[repos addObjectsFromArray:languageRepos]; // Manifest is delta, regular; loader reverses it.
		user[@"repos"] = repos;
		NSError* cause = nil;
		NSData* newUser = [NSJSONSerialization dataWithJSONObject:user options:NSJSONWritingPrettyPrinted error:&cause];
		if(!newUser || ![manager createDirectoryAtPath:target withIntermediateDirectories:YES attributes:nil error:&cause])
			return fail(error, @"Cannot prepare Korean patch directory", cause);
		for(NSString* name in patch[@"files"]) {
			if(![contents[name] writeToFile:[target stringByAppendingPathComponent:name] options:NSDataWritingAtomic error:&cause])
				return fail(error, @"Cannot update Korean translation", cause);
		}
		// Remove only files explicitly owned by the previous bundle's manifest.
		for(NSString* name in previous[@"files"]) {
			NSString* path = [target stringByAppendingPathComponent:name];
			if(![patch[@"files"] containsObject:name] && [manager fileExistsAtPath:path]) {
				if(!regularFileOrMissing(manager, path) || ![manager removeItemAtPath:path error:&cause])
					return fail(error, @"Cannot retire previous Korean patch file", cause);
			}
		}
		if(![newUser writeToFile:userPath options:NSDataWritingAtomic error:&cause])
			return fail(error, @"Cannot update Korean language repositories", cause);
		// Commit the version last; an interrupted upgrade is retried next launch.
		if(![[NSData dataWithContentsOfFile:inputManifest] writeToFile:outputManifest options:NSDataWritingAtomic error:&cause])
			return fail(error, @"Cannot record Korean patch version", cause);
		return true;
	}
}
}
}
