#pragma once
#include "raylib.h"
#include <string>
#include <vector>

struct WorldObject {
    std::string id;
    Vector3 position;
    Vector3 size;
    Color color;
};

std::vector<WorldObject> LoadWorldObjects(const char *path);
