#ifndef EDOPRO_KOREAN_TRANSLATION_H
#define EDOPRO_KOREAN_TRANSLATION_H

#include <algorithm>
#include <cwctype>
#include <string>
#include <utility>

namespace ygo {
inline bool HasHangul(const std::wstring& text) {
	return std::any_of(text.begin(), text.end(), [](wchar_t c) {
		return (c >= 0xAC00 && c <= 0xD7A3) || (c >= 0x1100 && c <= 0x11FF)
			|| (c >= 0x3130 && c <= 0x318F) || (c >= 0xA960 && c <= 0xA97F)
			|| (c >= 0xD7B0 && c <= 0xD7FF);
	});
}

// Delta databases overlap the regular pack, sometimes with blank or English
// fields. Merge each field independently so a partial row cannot erase Korean.
inline void MergeKoreanTranslation(std::wstring& current, std::wstring incoming) {
	if(incoming.empty() || std::all_of(incoming.begin(), incoming.end(), [](wchar_t c) { return std::iswspace(c); }))
		return;
	if(HasHangul(incoming) || !HasHangul(current))
		current = std::move(incoming);
}
}

#endif
