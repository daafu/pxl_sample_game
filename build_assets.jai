#load "../pxl/build_scripts/assets.jai";

#run {
    assets_begin("resources");
    assets_audio("sounds/*.wav", "");
    assets_font("fonts/APL333.ttf", "apl333", size = 40, range = 8);
    assets_spritepack("workshop.sp");
    assets_build();
}
