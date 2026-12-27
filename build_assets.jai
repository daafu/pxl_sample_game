#load "build_common.jai";
#load "../pxl/build_scripts/assets.jai";

#run {
    set_build_options_dc(.{do_output = false});
    asset_build_start(ifx OS == .WINDOWS then "../pxl/build/tools/respack.exe" else "../pxl/build/tools/respack");
    defer asset_build_finish();
    assert(make_directory_if_it_does_not_exist("build/assets", recursive = true));

    // Synthesize the sample's audio natively. Respack is a separate executable.
    audio := compiler_create_workspace("Workshop audio");
    host := get_build_options(audio);
    copy_commonly_propagated_fields(get_build_options(), *host);
    host.output_path = "build";
    host.output_executable_name = "compose";
    set_build_options(host, audio);

    if !compile(audio, "src/assets.jai") {
        return;
    }

    command := ifx OS == .WINDOWS then "build/compose.exe" else "./build/compose";
    sound := Process.run_command(command);
    assert(sound.type == .EXITED && sound.exit_code == 0, "Audio generation failed");
    respack("font", "resources/fonts/APL333.ttf",
        "build/assets/apl333.png", "build/assets/apl333.fnt", "40", "8");
    respack("spritepack", "resources/workshop.sp", "build/assets/workshop");
    respack("premultalpha", "build/assets/workshop");
    respack("resourcepack", "build/assets", "build/res.pak");
}
