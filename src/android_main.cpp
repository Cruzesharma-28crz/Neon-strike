/* raylib's Android NativeActivity bridge calls main(); forward into the game. */
extern "C" int neon_game_main(void);
int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    return neon_game_main();
}
