#include "raylib.h"
#include "raymath.h"
#include "object_loader.hpp"
#include <algorithm>
#include <cmath>
#include <string>
#include <vector>

namespace {
struct Target { Vector3 p; float phase; bool active; };
enum class Screen { Menu, Playing, Settings, Paused, Results };
enum class ViewMode { FirstPerson, ThirdPerson, TopDown };

constexpr int START_W = 1280;
constexpr int START_H = 720;
Screen screen = Screen::Menu;
ViewMode viewMode = ViewMode::FirstPerson;
Camera3D camera{};
Vector3 player{0.0f, 1.0f, 12.0f};
float yaw = 0.0f, pitch = 0.0f;
float fov = 82.0f, sensitivity = 0.16f;
float moveSpeed = 8.0f;
float score = 0.0f, elapsed = 0.0f;
bool shadows = true, clouds = true, highQuality = true;
std::vector<Target> targets;
std::vector<WorldObject> props;
Vector2 touchMove{};
bool touchMoveActive = false;

bool IsTouchDevice();
Color C(unsigned char r, unsigned char g, unsigned char b, unsigned char a = 255) { return {r,g,b,a}; }
bool Hit(Rectangle r, Vector2 p) { return CheckCollisionPointRec(p, r); }
void Button(Rectangle r, const char *label, bool selected = false) {
    DrawRectangleRounded(r, 0.16f, 8, selected ? C(0,155,185,235) : C(8,24,39,225));
    DrawRectangleRoundedLinesEx(r, 0.16f, 8, 2.0f, C(50,220,235,220));
    const int fs = 20;
    DrawText(label, (int)(r.x + (r.width - MeasureText(label, fs))*0.5f),
             (int)(r.y + (r.height-fs)*0.5f), fs, RAYWHITE);
}
void SpawnTargets() {
    targets.clear();
    for (int i=0; i<9; ++i) {
        const float a = (float)i * 0.698f;
        targets.push_back({{std::cos(a)*17.0f, 1.1f, -std::sin(a)*17.0f}, a*2.0f, true});
    }
    score = 0;
    elapsed = 0;
}
void SetCamera() {
    camera.target = {player.x, player.y + 0.45f, player.z};
    const Vector3 forward = {std::sin(yaw)*std::cos(pitch), std::sin(pitch), -std::cos(yaw)*std::cos(pitch)};
    if (viewMode == ViewMode::FirstPerson) {
        camera.position = {player.x, player.y + 0.62f, player.z};
        camera.target = Vector3Add(camera.position, forward);
    } else if (viewMode == ViewMode::ThirdPerson) {
        camera.position = Vector3Subtract(camera.target, Vector3Scale(forward, 7.0f));
        camera.position.y += 2.0f;
    } else {
        camera.position = {player.x, 27.0f, player.z + 0.01f};
        camera.target = {player.x, 0.0f, player.z};
    }
    camera.up = (viewMode == ViewMode::TopDown) ? Vector3{0,0,-1} : Vector3{0,1,0};
    camera.fovy = fov;
    camera.projection = CAMERA_PERSPECTIVE;
}
void DrawWorld() {
    DrawPlane({0,0,0}, {100,100}, C(28,42,54));
    for (int i=-5; i<=5; ++i) {
        DrawLine3D({(float)i*8,0.02f,-42},{(float)i*8,0.02f,42},C(48,67,78,110));
        DrawLine3D({-42,0.02f,(float)i*8},{42,0.02f,(float)i*8},C(48,67,78,110));
    }
    DrawCube({0,2,-44},{90,4,1},C(14,29,43));
    DrawCube({0,2,44},{90,4,1},C(14,29,43));
    DrawCube({-44,2,0},{1,4,90},C(14,29,43));
    DrawCube({44,2,0},{1,4,90},C(14,29,43));
    for (const auto &o : props) {
        if (shadows) DrawCube({o.position.x,0.04f,o.position.z}, {o.size.x*1.05f,0.04f,o.size.z*1.05f}, Fade(BLACK,0.22f));
        DrawCubeV(o.position,o.size,o.color);
        DrawCubeWiresV(o.position,o.size,C(76,112,132,180));
    }
    if (clouds) {
        for (int i=0;i<(highQuality ? 8 : 3);++i) {
            const float x = (float)((i*17)%70)-35.0f;
            const float z = (float)((i*29)%70)-35.0f;
            DrawSphere({x,23.0f,z},3.4f,Fade(C(170,194,211),0.45f));
        }
    }
    for (const auto &t : targets) if (t.active) {
        DrawCylinder({t.p.x,t.p.y-0.5f,t.p.z},0.42f,0.42f,1.3f,10,C(0,184,205));
        DrawSphere({t.p.x,t.p.y+0.35f,t.p.z},0.43f,C(255,132,62));
        DrawSphere({t.p.x,t.p.y+0.35f,t.p.z},0.18f,C(245,245,240));
        DrawCircle3D({t.p.x,0.025f,t.p.z},0.8f,{1,0,0},90,C(40,220,230,180));
    }
    if (viewMode != ViewMode::FirstPerson) DrawCube({player.x,player.y,player.z},{0.8f,1.7f,0.55f},C(0,205,224));
}
void TagTarget() {
    SetCamera();
    const Ray ray = GetScreenToWorldRay({(float)GetScreenWidth()*0.5f,(float)GetScreenHeight()*0.5f},camera);
    for (auto &t : targets) {
        if (!t.active) continue;
        const BoundingBox box = {{t.p.x-0.58f,t.p.y-0.55f,t.p.z-0.58f},{t.p.x+0.58f,t.p.y+0.85f,t.p.z+0.58f}};
        const RayCollision hit = GetRayCollisionBox(ray,box);
        if (hit.hit) { t.active=false; score += 100; break; }
    }
    if (std::none_of(targets.begin(),targets.end(),[](const Target &t){return t.active;})) screen=Screen::Results;
}
void ResetMatch() {
    player={0,1,12}; yaw=0; pitch=0; viewMode=ViewMode::FirstPerson;
    SpawnTargets(); screen=Screen::Playing; DisableCursor();
}
void UpdateTouch() {
    touchMove={0,0}; touchMoveActive=false;
    const int count=GetTouchPointCount();
    for (int i=0;i<count;++i) {
        const Vector2 p=GetTouchPosition(i);
        const Vector2 d=GetTouchDelta(i);
        if (p.x < GetScreenWidth()*0.48f) {
            touchMove={(p.x-105.0f)/72.0f,(p.y-(GetScreenHeight()-120.0f))/72.0f};
            touchMove=Vector2Clamp(touchMove,{-1,-1},{1,1});
            touchMoveActive=true;
        } else {
            yaw -= d.x*sensitivity*0.012f;
            pitch = Clamp(pitch-d.y*sensitivity*0.010f,-1.15f,1.15f);
        }
    }
}
void UpdateGame(float dt) {
    UpdateTouch();
    elapsed += dt;
    Vector2 move={0,0};
    if (IsKeyDown(KEY_W)||IsKeyDown(KEY_UP)) move.y -= 1;
    if (IsKeyDown(KEY_S)||IsKeyDown(KEY_DOWN)) move.y += 1;
    if (IsKeyDown(KEY_A)||IsKeyDown(KEY_LEFT)) move.x -= 1;
    if (IsKeyDown(KEY_D)||IsKeyDown(KEY_RIGHT)) move.x += 1;
    if (IsGamepadAvailable(0)) {
        move.x += GetGamepadAxisMovement(0,GAMEPAD_AXIS_LEFT_X);
        move.y += GetGamepadAxisMovement(0,GAMEPAD_AXIS_LEFT_Y);
        yaw -= GetGamepadAxisMovement(0,GAMEPAD_AXIS_RIGHT_X)*sensitivity*dt*3.5f;
        pitch = Clamp(pitch+GetGamepadAxisMovement(0,GAMEPAD_AXIS_RIGHT_Y)*sensitivity*dt*2.8f,-1.15f,1.15f);
    }
    if (touchMoveActive) move=Vector2Add(move,touchMove);
    if (Vector2Length(move)>1) move=Vector2Normalize(move);
    const Vector3 forward={std::sin(yaw),0,-std::cos(yaw)};
    const Vector3 right={std::cos(yaw),0,std::sin(yaw)};
    const Vector3 delta=Vector3Scale(Vector3Add(Vector3Scale(right,move.x),Vector3Scale(forward,-move.y)),moveSpeed*dt);
    player=Vector3Add(player,delta);
    player.x=Clamp(player.x,-40,40); player.z=Clamp(player.z,-40,40);
    for (auto &t : targets) if (t.active) {
        t.p.x += std::sin(elapsed*0.8f+t.phase)*dt*0.8f;
        t.p.z += std::cos(elapsed*0.6f+t.phase)*dt*0.45f;
    }
    if (IsMouseButtonDown(MOUSE_BUTTON_RIGHT)) {
        const Vector2 md=GetMouseDelta();
        yaw -= md.x*sensitivity*0.008f;
        pitch = Clamp(pitch-md.y*sensitivity*0.008f,-1.15f,1.15f);
    }
    if (IsKeyPressed(KEY_V) || IsGamepadButtonPressed(0,GAMEPAD_BUTTON_RIGHT_THUMB)) viewMode=(ViewMode)(((int)viewMode+1)%3);
    if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) TagTarget();
    if (IsGestureDetected(GESTURE_TAP)) {
        const Vector2 tap = GetTouchPosition(0);
        const Rectangle tagButton = {(float)GetScreenWidth()-145.0f,(float)GetScreenHeight()-118.0f,112,78};
        const Rectangle cameraButton = {(float)GetScreenWidth()-145.0f,(float)GetScreenHeight()-210.0f,112,62};
        if (Hit(tagButton,tap)) TagTarget();
        else if (Hit(cameraButton,tap)) viewMode=(ViewMode)(((int)viewMode+1)%3);
    }
    if (IsKeyPressed(KEY_SPACE) || IsGamepadButtonPressed(0,GAMEPAD_BUTTON_RIGHT_FACE_DOWN)) TagTarget();
    if (IsGamepadButtonPressed(0,GAMEPAD_BUTTON_RIGHT_TRIGGER_1)) TagTarget();
    SetCamera();
}
void DrawHud() {
    DrawRectangle(0,0,GetScreenWidth(),58,Fade(C(4,12,22),0.84f));
    DrawText("NEON STRIKE",22,13,27,C(56,224,235));
    DrawText(TextFormat("SCORE  %04.0f",score),GetScreenWidth()-190,18,20,RAYWHITE);
    DrawText(TextFormat("TARGETS  %d", (int)std::count_if(targets.begin(),targets.end(),[](const Target&t){return t.active;})),GetScreenWidth()-360,18,18,C(255,177,106));
    const int cx=GetScreenWidth()/2, cy=GetScreenHeight()/2;
    DrawLine(cx-12,cy,cx-4,cy,RAYWHITE); DrawLine(cx+4,cy,cx+12,cy,RAYWHITE);
    DrawLine(cx,cy-12,cx,cy-4,RAYWHITE); DrawLine(cx,cy+4,cx,cy+12,RAYWHITE);
    if (IsTouchDevice()) {
        DrawCircleLines(100,GetScreenHeight()-120,62,C(130,220,230,170));
        DrawCircle(100+(int)(touchMove.x*35),GetScreenHeight()-120+(int)(touchMove.y*35),19,C(70,205,220,170));
        Button({GetScreenWidth()-145.0f,GetScreenHeight()-118.0f,112,78},"TAG");
        Button({GetScreenWidth()-145.0f,GetScreenHeight()-210.0f,112,62},"CAM");
        if (IsGestureDetected(GESTURE_TAP)) {
            const Vector2 p=GetGestureDragVector();
            (void)p;
        }
    } else {
        DrawText("WASD MOVE  |  RIGHT MOUSE AIM  |  SPACE TAG  |  V CAMERA",22,GetScreenHeight()-34,17,C(205,220,230));
    }
}
bool IsTouchDevice() {
#if defined(__ANDROID__)
    return true;
#else
    return GetTouchPointCount()>0 || GetGestureDetected(GESTURE_TAP);
#endif
}
} // namespace

extern "C" int neon_game_main(void) {
    SetConfigFlags(FLAG_MSAA_4X_HINT | FLAG_WINDOW_RESIZABLE);
    InitWindow(START_W,START_H,"NEON STRIKE");
    SetTargetFPS(60);
    camera={};
    camera.position={0,2,16}; camera.target={0,1,0}; camera.up={0,1,0};
    camera.fovy=fov; camera.projection=CAMERA_PERSPECTIVE;
    props=LoadWorldObjects("resources/Objects/arena.xml");
    props.reserve(props.size()+16);
    const auto cover=LoadWorldObjects("resources/Objects/cover.xml");
    for (const auto &o : cover) props.push_back(o);
    SpawnTargets();
    while (!WindowShouldClose()) {
        const float dt=std::min(GetFrameTime(),0.04f);
        if (screen==Screen::Playing) {
            if (IsKeyPressed(KEY_ESCAPE) || IsGamepadButtonPressed(0,GAMEPAD_BUTTON_MIDDLE)) { screen=Screen::Paused; EnableCursor(); }
            else UpdateGame(dt);
        }
        if (screen==Screen::Menu) {
            if (IsKeyPressed(KEY_ENTER) || IsKeyPressed(KEY_SPACE)) ResetMatch();
        }
        BeginDrawing();
        ClearBackground(C(7,15,27));
        if (screen==Screen::Playing || screen==Screen::Paused || screen==Screen::Results) {
            BeginMode3D(camera); DrawWorld(); EndMode3D(); DrawHud();
        }
        if (screen==Screen::Menu) {
            DrawRectangleGradientH(0,0,GetScreenWidth(),GetScreenHeight(),C(5,13,25),C(12,46,60));
            DrawText("NEON",70,95,82,RAYWHITE);
            DrawText("STRIKE",70,177,82,C(48,220,235));
            DrawText("MOBILE 3D TRAINING ARENA",76,285,22,C(166,195,208));
            Button({75,360,240,62},"START MATCH",true);
            DrawText("ENTER / SPACE TO START",82,442,17,C(170,190,205));
            DrawText("C++17  |  RAYLIB  |  XML WORLD OBJECTS",76,GetScreenHeight()-48,16,C(94,135,153));
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT) && Hit({75,360,240,62},GetMousePosition())) ResetMatch();
            if (IsTouchDevice() && GetTouchPointCount()>0 && Hit({75,360,240,62},GetTouchPosition(0))) ResetMatch();
        } else if (screen==Screen::Settings) {
            DrawRectangle(0,0,GetScreenWidth(),GetScreenHeight(),Fade(BLACK,0.75f));
            DrawText("CUSTOMIZATION",70,70,42,RAYWHITE);
            DrawText(TextFormat("FIELD OF VIEW: %.0f",fov),80,165,24,RAYWHITE);
            Button({80,210,90,48},"FOV -"); Button({185,210,90,48},"FOV +");
            DrawText(TextFormat("SENSITIVITY: %.2f",sensitivity),80,290,24,RAYWHITE);
            Button({80,335,90,48},"SENS -"); Button({185,335,90,48},"SENS +");
            Button({80,425,220,50},shadows?"SHADOWS: ON":"SHADOWS: OFF");
            Button({320,425,220,50},clouds?"CLOUDS: ON":"CLOUDS: OFF");
            Button({560,425,220,50},highQuality?"QUALITY: HIGH":"QUALITY: LOW");
            Button({80,520,180,54},"BACK",true);
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
                Vector2 p=GetMousePosition();
                if (Hit({80,210,90,48},p)) fov=Clamp(fov-3,55,110);
                if (Hit({185,210,90,48},p)) fov=Clamp(fov+3,55,110);
                if (Hit({80,335,90,48},p)) sensitivity=Clamp(sensitivity-0.02f,0.04f,0.6f);
                if (Hit({185,335,90,48},p)) sensitivity=Clamp(sensitivity+0.02f,0.04f,0.6f);
                if (Hit({80,425,220,50},p)) shadows=!shadows;
                if (Hit({320,425,220,50},p)) clouds=!clouds;
                if (Hit({560,425,220,50},p)) highQuality=!highQuality;
                if (Hit({80,520,180,54},p)) screen=Screen::Menu;
            }
        } else if (screen==Screen::Paused) {
            DrawRectangle(0,0,GetScreenWidth(),GetScreenHeight(),Fade(BLACK,0.7f));
            DrawText("PAUSED",80,110,54,RAYWHITE);
            Button({80,220,220,58},"RESUME",true);
            Button({80,300,220,58},"SETTINGS");
            Button({80,380,220,58},"MAIN MENU");
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
                Vector2 p=GetMousePosition();
                if (Hit({80,220,220,58},p)) { screen=Screen::Playing; DisableCursor(); }
                if (Hit({80,300,220,58},p)) screen=Screen::Settings;
                if (Hit({80,380,220,58},p)) { screen=Screen::Menu; EnableCursor(); }
            }
        } else if (screen==Screen::Results) {
            DrawRectangle(0,0,GetScreenWidth(),GetScreenHeight(),Fade(BLACK,0.76f));
            DrawText("ARENA CLEARED",70,120,48,C(65,230,220));
            DrawText(TextFormat("FINAL SCORE  %.0f",score),76,205,30,RAYWHITE);
            Button({76,290,230,58},"PLAY AGAIN",true);
            Button({76,370,230,58},"MAIN MENU");
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
                Vector2 p=GetMousePosition();
                if (Hit({76,290,230,58},p)) ResetMatch();
                if (Hit({76,370,230,58},p)) screen=Screen::Menu;
            }
        }
        if (screen==Screen::Menu && IsMouseButtonPressed(MOUSE_BUTTON_RIGHT)) screen=Screen::Settings;
        EndDrawing();
    }
    CloseWindow();
    return 0;
}

#ifndef NEON_ANDROID
int main() { return neon_game_main(); }
#endif
