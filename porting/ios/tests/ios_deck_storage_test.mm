#import <Foundation/Foundation.h>
#include "../../../gframe/iOS/ios_deck_storage.h"
#include <cassert>
#include <cstdlib>
#include <cstdio>

static void require(bool value, const std::string& message) {
	if(!value) {
		std::fprintf(stderr, "Deck storage test failed: %s\n", message.c_str());
		std::abort();
	}
}

int main() {
	@autoreleasepool {
		auto* manager = [NSFileManager defaultManager];
		NSString* root = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
		NSString* resources = [root stringByAppendingPathComponent:@"Bundle"];
		NSString* documents = [root stringByAppendingPathComponent:@"Documents"];
		NSString* sourceDeck = [resources stringByAppendingPathComponent:@"deck"];
		NSString* userDeck = [documents stringByAppendingPathComponent:@"deck"];
		require([manager createDirectoryAtPath:sourceDeck withIntermediateDirectories:YES attributes:nil error:nullptr], "create bundle fixture");
		NSString* name = @"[Tactical-Try Deck] Evil★Twin 한글";
		NSString* filename = [name stringByAppendingString:@".ydk"];
		NSString* input = [sourceDeck stringByAppendingPathComponent:filename];
		NSString* output = [userDeck stringByAppendingPathComponent:filename];
		require([@"#main\n89631139\n#extra\n!side\n" writeToFile:input atomically:YES encoding:NSUTF8StringEncoding error:nullptr], "write bundle fixture");
		require([manager setAttributes:@{NSFilePosixPermissions: @0444, NSFileImmutable: @YES} ofItemAtPath:input error:nullptr], "lock bundle fixture");
		std::string error;
		using porting::ios::seedBundledDecks;
		using porting::ios::removeDeckFile;
		require(seedBundledDecks(resources.UTF8String, documents.UTF8String, false, error), error);
		require([manager fileExistsAtPath:output], "starter deck was copied");
		auto attributes = [manager attributesOfItemAtPath:output error:nullptr];
		require(([attributes[NSFilePosixPermissions] unsignedIntegerValue] & 0200) != 0, "copied deck is writable");
		require(![attributes[NSFileImmutable] boolValue], "copied deck is unlocked");
		std::puts("PASS: locked bundle deck becomes a writable user copy");

		// Emulate an existing installation whose copied file/directory retained
		// restrictive attributes. The selected deck must be removable immediately.
		require([manager setAttributes:@{NSFilePosixPermissions: @0444, NSFileImmutable: @YES} ofItemAtPath:output error:nullptr], "lock existing deck");
		require([manager setAttributes:@{NSFilePosixPermissions: @0500} ofItemAtPath:userDeck error:nullptr], "make deck directory read-only");
		require(removeDeckFile(userDeck.UTF8String, name.UTF8String, error), error);
		require(![manager fileExistsAtPath:output], "deleted file is absent");
		require([manager fileExistsAtPath:input], "bundle original is preserved");
		require(seedBundledDecks(resources.UTF8String, documents.UTF8String, true, error), error);
		require(![manager fileExistsAtPath:output], "deleted starter deck stays deleted after relaunch");
		require(removeDeckFile(userDeck.UTF8String, name.UTF8String, error), "stale list entry is harmless");
		std::puts("PASS: immediate deletion, Unicode filename, relaunch and stale list entry");

		NSString* custom = [userDeck stringByAppendingPathComponent:@"My Deck.ydk"];
		require([@"user-edited content" writeToFile:custom atomically:YES encoding:NSUTF8StringEncoding error:nullptr], "save custom deck");
		require([manager removeItemAtPath:[documents stringByAppendingPathComponent:@".edopro-decks-initialized"] error:nullptr], "emulate old installation");
		require(seedBundledDecks(resources.UTF8String, documents.UTF8String, true, error), error);
		require(![manager fileExistsAtPath:output], "upgrade does not restore removed starter decks");
		require([[NSString stringWithContentsOfFile:custom encoding:NSUTF8StringEncoding error:nullptr] isEqual:@"user-edited content"], "upgrade preserves custom deck bytes");
		std::puts("PASS: migration from a previous IPA preserves user edits and removals");

		require(!removeDeckFile(userDeck.UTF8String, "../outside", error) && !error.empty(), "reject path traversal");
		NSString* unexpected = [userDeck stringByAppendingPathComponent:@"Directory.ydk"];
		require([manager createDirectoryAtPath:unexpected withIntermediateDirectories:NO attributes:nil error:nullptr], "create non-file fixture");
		require(!removeDeckFile(userDeck.UTF8String, "Directory", error) && !error.empty(), "do not recursively delete a directory");
		require([manager fileExistsAtPath:unexpected], "directory remains untouched");
		NSString* symlink = [userDeck stringByAppendingPathComponent:@"Link.ydk"];
		require([manager createSymbolicLinkAtPath:symlink withDestinationPath:custom error:nullptr], "create symlink fixture");
		require(removeDeckFile(userDeck.UTF8String, "Link", error), error);
		require([manager fileExistsAtPath:custom], "deleting link preserves its target");
		std::puts("PASS: scoped removal, error reporting, directories and symlinks");

		require([manager setAttributes:@{NSFileImmutable: @NO} ofItemAtPath:input error:nullptr], "unlock test fixture");
		require([manager removeItemAtPath:root error:nullptr], "remove temporary test fixtures");
	}
}
