#load "../pxl/build_scripts/assets.jai";
S :: #import "String";

#run {
    set_build_options_dc(.{do_output = false});
    asset_build_start(ifx OS == .WINDOWS then "../pxl/build/tools/respack.exe" else "../pxl/build/tools/respack");
    defer asset_build_finish();

    for file: file_list("resources/sounds") {
        if !S.ends_with_nocase(file, ".wav") {
            continue;
        }

        name := S.path_filename(file);
        changed, folder := asset_step(tprint("sounds/%", name), .[file]);

        if changed {
            assert(copy_file(file, tprint("%/%", folder, name)));
        }
    }

    dirty, out := asset_step("font", .["resources/fonts/APL333.ttf"]);

    if dirty {
        respack("font", "resources/fonts/APL333.ttf", tprint("%/apl333.png", out), tprint("%/apl333.fnt", out), "40", "8");
    }

    dirty, out = asset_step("workshop", .["resources/workshop.sp", "resources/sprites"]);

    if dirty {
        folder := tprint("%/workshop", out);
        respack("spritepack", "resources/workshop.sp", folder);
        respack("premultalpha", folder);
    }

    asset_build_commit();
}
