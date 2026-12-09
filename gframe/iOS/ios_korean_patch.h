#ifndef EDOPRO_IOS_KOREAN_PATCH_H
#define EDOPRO_IOS_KOREAN_PATCH_H
#include <string>
namespace porting {
namespace ios {
bool installKoreanPatch(const std::string& resources, const std::string& documents, std::string& error);
}
}
#endif
