#import "Basic";
#import "Compiler";
#import "File";
#import "File_Utilities";
#load "../pxl/build_scripts/desktop.jai";
S :: #import "String";

stage :: (source: string, dest: string) {
    stamp: Apollo_Time;
    n: int;
    exists: bool;
    time, size, found := file_modtime_and_size(source);
    assert(found, "Missing %. Keep pxl beside pxl_sample_game.", source);
    stamp, n, exists = file_modtime_and_size(dest);

    if !exists || stamp < time || n != size {
        assert(copy_file(source, dest));
    }
}

compile_web :: (workspace: Workspace, source: string, wasm: string) -> bool {
    names: [..]string;

    compiler_begin_intercept(workspace);

    defer {
        compiler_end_intercept(workspace);
    }

    add_build_file(source, workspace);

    add_build_file("../pxl/modules/PXL/entry.jai", workspace);

    while true {
        msg := compiler_wait_for_message();

        if msg.kind == .FILE {
            file := cast(*Message_File)msg;
            array_add(*names, copy_string(file.fully_pathed_filename));
        }

        if msg.kind == .COMPLETE {
            if (cast(*Message_Complete)msg).error_code != .NONE {
                return false;
            }

            break;
        }
    }

    // Keep the lengths and basenames of diagnostic paths intact.
    data, ok := read_entire_file(wasm);
    assert(ok);

    for field: S.split(data, "\0") {
        if !S.ends_with(field, ".jai") {
            continue;
        }

        for names {
            if field == it {
                memset(field.data, 32, field.count - S.path_filename(field).count);
                break;
            }
        }
    }

    assert(write_entire_file(wasm, data));

    return true;
}

module_paths :: (web: bool) -> []string {
    paths: [..]string;
    array_add(*paths, "../pxl/modules");
    array_add(*paths, "../pxl/src");

    if web {
        array_add(*paths, "../pxl/src/runtime/web");
    }

    for get_build_options().import_path {
        array_add(*paths, it);
    }

    return paths;
}

sample :: (web: bool) {
    opt := get_build_options();
    set_build_options_dc(.{do_output = false});
    opt.import_path = module_paths(web);
    args := opt.compile_time_command_line;

    if !web && desktop_release(opt) {
        build_desktop_release(opt, "src/main.jai", "workshop", root = "../pxl");

        return;
    }

    out := ifx web then "build/web" else "build/desktop";

    if !web && (release_test(opt) || (args.count == 1 && args[0] == "reload-release")) {
        optimize_desktop(*opt);
        out = RELEASE_TEST_DIR;
    }

    assert(make_directory_if_it_does_not_exist(out, recursive = true));
    opt.output_path = out;

    if !web && args.count && !release_test(opt) {
        assert(args.count == 1 && (args[0] == "reload" || args[0] == "reload-release"),
            "Expected: jai build_desktop.jai [- reload | reload-release | release | release-test]");
        build_game_library(opt, "src/main.jai");

        return;
    }

    if web {
        assert(file_exists("build/res.pak"), "Missing build/res.pak. Run jai build_assets.jai first.");
        stage("build/res.pak", tprint("%/res.pak", out));
    }
    else {
        assert(is_directory("build/assets"), "Run jai build_assets.jai first.");
    }

    stage_game_notices(out, web, root = "../pxl");

    if web {
        Process :: #import "Process";
        game := compiler_create_workspace("Timber & Twine");
        files := string.["index.html", "splash.js", "runtime.js", "input.js", "audio.js",
            "webgl.js", "resources.js", "records.js"];

        for files {
            stage(tprint("../pxl/src/runtime/web/%", it), tprint("%/%", out, it));
        }

        opt.os_target = .WASM;
        opt.cpu_target = .CUSTOM;
        opt.backend = .LLVM;
        opt.output_executable_name = "pxl";
        opt.backtrace_on_crash = .OFF;
        opt.llvm_options.target_system_features = "+bulk-memory";
        opt.llvm_options.enable_split_modules = false;
        opt.llvm_options.function_sections = true;
        set_optimization(*opt, .OPTIMIZED_SMALL, preserve_debug_info = false);
        opt.stack_trace = false;
        opt.array_bounds_check = .ON;
        opt.null_pointer_check = .ON;
        opt.dead_code_elimination = .ALL;
        opt.additional_linker_arguments = .["--stack-first", "-z", "stack-size=1048576", "--wrap=memcmp",
            "--wrap=strlen", "--strip-all", "--no-export-dynamic", "--export=main", "--export=pxl_frame", "--export=pxl_input"];
        set_build_options(opt, game);
        remap_import(game, "*", "Default_Allocator", "Web_Allocator");

        if !compile_web(game, "src/main.jai", "build/web/pxl.wasm") {
            return;
        }

        // Include only staged game files, with index.html at the archive root.
        command: [..]string;

        #if OS == .WINDOWS {
            array_add(*command, "py");
            array_add(*command, "-3");
        }
        else {
            array_add(*command, "python3");
        }

        for string.["-m", "zipfile", "-c", "../web.zip", "pxl.wasm", "res.pak", "THIRD_PARTY_NOTICES.txt"] {
            array_add(*command, it);
        }

        for files {
            array_add(*command, it);
        }

        result := Process.run_command(..command, working_directory = out);
        assert(result.type == .EXITED && result.exit_code == 0, "Could not create build/web.zip. Check Python 3 is on PATH.");
    }
    else {
        build_game_library(opt, "src/main.jai");
    }
}
