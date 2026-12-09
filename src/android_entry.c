/* Android NativeActivity entry shim. The actual game is C++ in main.cpp. */
extern int neon_game_main(void);
int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    return neon_game_main();
}
