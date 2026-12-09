#import <Foundation/Foundation.h>
#include "../../../gframe/iOS/ios_korean_patch.h"
#include <cstdlib>
#include <cstdio>

static void require(bool value, const std::string& message) {
	if(!value) {
		std::fprintf(stderr, "Korean patch test failed: %s\n", message.c_str());
		std::abort();
	}
}
static void writeText(NSString* path, NSString* text) {
	require([text writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nullptr], "write fixture");
}
static NSString* readText(NSString* path) {
	return [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nullptr];
}
static void writeJSON(NSString* path, id object) {
	require([[NSJSONSerialization dataWithJSONObject:object options:0 error:nullptr]
		writeToFile:path atomically:YES], "write JSON fixture");
}
static NSDictionary* readJSON(NSString* path) {
	return [NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfFile:path] options:0 error:nullptr];
}

int main() {
	@autoreleasepool {
		auto* manager = [NSFileManager defaultManager];
		NSString* root = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
		NSString* resources = [root stringByAppendingPathComponent:@"Bundle"];
		NSString* documents = [root stringByAppendingPathComponent:@"Documents"];
		NSString* relative = @"config/languages/Korean";
		NSString* source = [resources stringByAppendingPathComponent:relative];
		NSString* target = [documents stringByAppendingPathComponent:relative];
		for(NSString* directory in @[source, target, [documents stringByAppendingPathComponent:@"deck"]])
			require([manager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nullptr], "create fixture");
		NSString* manifestPath = [source stringByAppendingPathComponent:@"patch-manifest.json"];
		NSString* userPath = [documents stringByAppendingPathComponent:@"config/user_configs.json"];
		NSString* systemPath = [documents stringByAppendingPathComponent:@"config/system.conf"];
		NSString* deck = [documents stringByAppendingPathComponent:@"deck/내 덱.ydk"];
		NSString* custom = [target stringByAppendingPathComponent:@"my-custom.cdb"];
		NSString* cardPath = [target stringByAppendingPathComponent:@"cards.cdb"];
		NSString* deltaName = @"zz-delta-pre-imph.cdb";
		NSString* deltaPath = [target stringByAppendingPathComponent:deltaName];
		NSMutableArray* repositories = [NSMutableArray array];
		for(NSString* name in @[@"korean-delta", @"korean"])
			[repositories addObject:@{@"url": [@"https://github.com/Team-AllYGOPro/edopro-" stringByAppendingFormat:@"%@.git", name],
				@"repo_path": [@"./repositories/" stringByAppendingString:name], @"data_path": @".",
				@"is_language": @YES, @"language": @"Korean", @"should_read": @YES, @"should_update": @YES}];
		NSMutableDictionary* manifest = [NSMutableDictionary dictionaryWithDictionary:
			@{@"revision": @"patch-1", @"files": @[@"cards.cdb", deltaName], @"repositories": repositories}];
		writeJSON(manifestPath, manifest);
		writeText([source stringByAppendingPathComponent:@"cards.cdb"], @"updated regular Korean");
		writeText([source stringByAppendingPathComponent:deltaName], @"백아 full delta");
		writeText(cardPath, @"old regular Korean");
		writeText(custom, @"custom translation");
		writeText(systemPath, @"dpi_scale = 1.5\nlastdeck = 내 덱\n");
		writeText(deck, @"user saved deck");
		NSMutableDictionary* oldRepo = [[repositories[1] mutableCopy] autorelease];
		oldRepo[@"should_update"] = @NO;
		NSDictionary* unrelated = @{@"url": @"https://example.com/custom.git", @"repo_path": @"./custom"};
		writeJSON(userPath, @{@"custom_setting": @42, @"repos": @[oldRepo, unrelated]});
		std::string error;
		using porting::ios::installKoreanPatch;
		require(installKoreanPatch(resources.UTF8String, [documents stringByAppendingString:@"/"].UTF8String, error), error);
		require([readText(cardPath) isEqual:@"updated regular Korean"] && [readText(deltaPath) isEqual:@"백아 full delta"], "old installs receive all new text");
		require([readText(custom) isEqual:@"custom translation"] && [readText(deck) isEqual:@"user saved deck"], "preserve user data");
		require([readText(systemPath) isEqual:@"dpi_scale = 1.5\nlastdeck = 내 덱\n"], "preserve settings");
		NSDictionary* updated = readJSON(userPath);
		require([updated[@"custom_setting"] isEqual:@42] && [updated[@"repos"] count] == 3, "preserve custom configuration");
		require([updated[@"repos"][0] isEqual:unrelated], "preserve unrelated repositories");
		require([updated[@"repos"][1][@"url"] isEqual:repositories[0][@"url"]], "delta loads after regular in reverse repo order");
		require([updated[@"repos"][2][@"should_update"] isEqual:@NO], "preserve explicit update preference");
		std::puts("PASS: existing installation receives regular + delta and preserves decks/settings/custom DBs");

		writeText(deltaPath, @"newer live translation");
		require(installKoreanPatch(resources.UTF8String, documents.UTF8String, error), error);
		require([readText(deltaPath) isEqual:@"newer live translation"], "same version does not overwrite newer data");
		manifest[@"revision"] = @"patch-2";
		manifest[@"files"] = @[@"cards.cdb", @"zz-delta-new.cdb"];
		writeText([source stringByAppendingPathComponent:@"zz-delta-new.cdb"], @"new patch");
		writeJSON(manifestPath, manifest);
		require(installKoreanPatch(resources.UTF8String, documents.UTF8String, error), error);
		require(![manager fileExistsAtPath:deltaPath] && [manager fileExistsAtPath:custom], "retire only prior managed files");
		require([readJSON(userPath)[@"repos"] count] == 3, "upgrades do not duplicate repositories");
		std::puts("PASS: repeated launches preserve updates; newer bundles retire obsolete managed files");

		manifest[@"revision"] = @"patch-3";
		manifest[@"files"] = @[@"../outside.cdb"];
		writeJSON(manifestPath, manifest);
		require(!installKoreanPatch(resources.UTF8String, documents.UTF8String, error) && !error.empty(), "reject unsafe filenames");
		manifest[@"files"] = @[@"missing.cdb"];
		writeJSON(manifestPath, manifest);
		require(!installKoreanPatch(resources.UTF8String, documents.UTF8String, error), "missing source cannot commit migration");
		require([readJSON([target stringByAppendingPathComponent:@"patch-manifest.json"])[@"revision"] isEqual:@"patch-2"], "failed migration remains retryable");
		manifest[@"files"] = @[@"cards.cdb"];
		writeJSON(manifestPath, manifest);
		writeText(userPath, @"{broken user JSON");
		require(!installKoreanPatch(resources.UTF8String, documents.UTF8String, error), "invalid config is not replaced");
		require([readText(userPath) isEqual:@"{broken user JSON"], "preserve invalid config for repair");
		std::puts("PASS: invalid manifest, missing source and malformed user settings do not commit an upgrade");
		require([manager removeItemAtPath:root error:nullptr], "remove fixtures");
	}
}
