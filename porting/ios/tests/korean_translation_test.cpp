#include "../../../gframe/korean_translation.h"
#include <cassert>
#include <cstdio>

int main() {
	std::wstring name = L"백아의 기사 앤";
	for(const auto* partial : {L"", L" \r\n\t", L"Knight Ann"}) {
		ygo::MergeKoreanTranslation(name, partial);
		assert(name == L"백아의 기사 앤");
	}
	ygo::MergeKoreanTranslation(name, L"새 한국어 번역");
	assert(name == L"새 한국어 번역");
	std::wstring text = L"English fallback";
	ygo::MergeKoreanTranslation(text, L"카드를 1장 드로우한다.");
	assert(text == L"카드를 1장 드로우한다.");
	std::wstring prompt;
	ygo::MergeKoreanTranslation(prompt, L"English fallback");
	assert(prompt == L"English fallback");
	ygo::MergeKoreanTranslation(prompt, L"발동하시겠습니까?");
	ygo::MergeKoreanTranslation(prompt, L"");
	assert(prompt == L"발동하시겠습니까?");
	assert(ygo::HasHangul(L"ㄱㄴㄷ") && ygo::HasHangul(L"가"));
	assert(!ygo::HasHangul(L"123 English 日本語"));
	std::puts("PASS: partial delta rows preserve translated names, effects and prompts");
}
