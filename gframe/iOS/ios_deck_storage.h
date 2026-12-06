#ifndef EDOPRO_IOS_DECK_STORAGE_H
#define EDOPRO_IOS_DECK_STORAGE_H

#include <string>

namespace porting {
namespace ios {

// These functions operate on the writable deck directory, never the app bundle.
bool removeDeckFile(const std::string& directory, const std::string& name, std::string& error);
bool seedBundledDecks(const std::string& resources, const std::string& documents,
	bool existingInstall, std::string& error);

}
}

#endif
