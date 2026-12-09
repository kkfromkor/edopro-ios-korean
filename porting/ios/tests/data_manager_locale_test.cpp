// Link the production SQLite parser and card-text accessors, not a reimplementation.
#include "data_manager.h"
#include "game_config.h"
#include "korean_translation.h"
#include <filesystem>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <array>

namespace ygo {
GameConfig* gGameConfig = nullptr;
DataManager* gDataManager = nullptr;
// Only application configuration/bootstrap and error UI are replaced. All
// database parsing, UTF decoding, localization binding and accessors are real.
GameConfig::GameConfig() { locale = EPRO_TEXT("Korean"); }
epro::path_string Utils::GetAbsolutePath(epro::path_stringview path) {
	return std::filesystem::absolute(std::string(path)).string();
}
void ErrorLog(epro::stringview message) { std::cerr << message << '\n'; }
}

static void require(bool ok, const std::string& message) {
	if(!ok) throw std::runtime_error(message);
}

int main(int argc, char** argv) {
	try {
		require(argc >= 3, "Pass resource and fixture directories");
		const auto resources = std::filesystem::path(argv[1]);
		const auto fixture = std::filesystem::path(argv[2]);
		const bool baseline = argc > 3 && std::string(argv[3]) == "--expect-build8-regression";
		ygo::GameConfig config;
		ygo::gGameConfig = &config;
		std::vector<std::string> databases;
		for(const auto& entry : std::filesystem::directory_iterator(resources / "config/languages/Korean"))
			if(entry.path().extension() == ".cdb") databases.push_back(entry.path().string());
		std::sort(databases.begin(), databases.end(), ygo::Utils::CompareIgnoreCase<std::string>);
		require(databases.size() == 26, "Every packaged regular/delta database must be loaded");
		nlohmann::json expected;
		std::ifstream(fixture / "expected.json") >> expected;
		const auto english = (fixture / "english-gameplay.cdb").string();
		auto loadLocale = [&](ygo::DataManager& data) {
			for(const auto& path : databases) require(data.LoadLocaleDB(path), "Cannot load " + path);
		};
		auto check = [&](ygo::DataManager& data, const char* scenario) {
			size_t fields = 0;
			for(const auto& item : expected.items()) {
				const auto code = static_cast<uint32_t>(std::stoul(item.key()));
				for(size_t field = 0; field < 18; ++field) {
					const auto wanted = BufferIO::DecodeUTF8(item.value()[field].get<std::string>());
					if(!ygo::HasHangul(wanted)) continue;
					const auto actual = field == 0 ? data.GetName(code) : field == 1 ? data.GetText(code)
						: data.GetDesc((uint64_t(code) << 20) | (field - 2), false);
					require(actual == wanted, std::string(scenario) + ": card " + item.key() + " field "
						+ std::to_string(field) + " returned " + BufferIO::EncodeUTF8(actual));
					++fields;
				}
				const auto& strings = data.cards.at(code).GetStrings(); // Deck-search result rows.
				require((strings.name.empty() || strings.name == data.GetName(code))
					&& (strings.text.empty() || strings.text == data.GetText(code)), "Search and detail must agree");
			}
			require(fields == 63030, "Expected all currently available Korean fields");
			std::cout << "PASS: " << scenario << ": " << fields << " Korean display fields; screenshot card = "
				<< BufferIO::EncodeUTF8(data.GetName(101403012)) << '\n';
		};
		{
			ygo::DataManager data;
			ygo::gDataManager = &data;
			require(data.LoadDB(english), "Load gameplay before language");
			loadLocale(data);
			check(data, "gameplay before locale");
			require(data.LoadDB(english), "Update gameplay after language");
			check(data, "English gameplay update preserves locale");
			data.ClearLocaleTexts();
			require(data.GetName(101403012) == L"Sinful Spoils of the White Crow Forest", "English selection clears Korean");
			loadLocale(data);
			check(data, "switch back to Korean with gameplay loaded");
		}
		{
			ygo::DataManager data;
			ygo::gDataManager = &data;
			loadLocale(data);
			// The card repo has not finished yet. Reapplying the language clears
			// old strings but must not leave null entries that swallow new bindings.
			data.ClearLocaleTexts();
			loadLocale(data);
			require(data.LoadDB(english), "Delayed gameplay repository");
			if(baseline) {
				require(data.GetName(101403012) == L"Sinful Spoils of the White Crow Forest", "Build 8 regression must reproduce");
				require(data.GetText(101403012) == L"You can Special Summon this card (from your hand).", "Build 8 effect regression");
				std::cout << "REPRODUCED build 8: card 101403012 displays English name/effect despite loaded Korean CDBs\n";
				return 0;
			}
			check(data, "locale reload before delayed gameplay repository");
			data.ClearLocaleTexts();
			require(data.LoadDB(english), "Gameplay update while language disabled");
			loadLocale(data);
			check(data, "reload after another repository update");
		}
	} catch(const std::exception& error) {
		std::cerr << "FAIL: " << error.what() << '\n';
		return 1;
	}
}
