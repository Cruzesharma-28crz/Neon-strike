#include "object_loader.hpp"
#include <cstdlib>
#include <regex>
#include <string>

static std::string Attr(const std::string &tag, const char *name, const char *fallback) {
    const std::regex re(std::string(name) + R"(\s*=\s*"([^"]*)")");
    std::smatch m;
    return std::regex_search(tag, m, re) ? m[1].str() : fallback;
}
static float Number(const std::string &tag, const char *name, float fallback) {
    const std::string s = Attr(tag, name, "");
    return s.empty() ? fallback : std::strtof(s.c_str(), nullptr);
}
std::vector<WorldObject> LoadWorldObjects(const char *path) {
    std::vector<WorldObject> result;
    char *raw = LoadFileText(path);
    if (!raw) return result;
    const std::string xml(raw);
    UnloadFileText(raw);
    const std::regex objectRe(R"(<object\b[^>]*/>)");
    for (std::sregex_iterator it(xml.begin(), xml.end(), objectRe), end; it != end; ++it) {
        const std::string tag = it->str();
        WorldObject o;
        o.id = Attr(tag, "id", "Object");
        o.position = {Number(tag, "x", 0), Number(tag, "y", 0), Number(tag, "z", 0)};
        o.size = {Number(tag, "sx", 2), Number(tag, "sy", 2), Number(tag, "sz", 2)};
        o.color = {
            (unsigned char)(Number(tag, "r", 0.25f) * 255),
            (unsigned char)(Number(tag, "g", 0.35f) * 255),
            (unsigned char)(Number(tag, "b", 0.45f) * 255),
            255
        };
        result.push_back(o);
    }
    return result;
}
