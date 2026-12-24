#import "Basic";
#import "Compiler";
#import "File";
#import "File_Utilities";
Process :: #import "Process";
#load "../pxl/build_notices.jai";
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

// Wait for a successful host build before invoking the tool. For a web
// build also retain the compiler's list of source locations for packaging.
compile :: (workspace: Workspace, source: string, wasm := "") -> bool {
    names: [..]string;

    compiler_begin_intercept(workspace);

    defer {
        compiler_end_intercept(workspace);
    }

    add_build_file(source, workspace);

    while true {
        msg := compiler_wait_for_message();

        if wasm && msg.kind == .FILE {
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

    // Stripping symbols leaves runtime diagnostic paths. Keep their lengths
    // and basenames intact so that embedded pointers remain valid.

    if wasm {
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
    }

    return true;
}

sample :: (web: bool) {
    out: string;
    paths: [..]string;
    cook: Workspace;
    host: Build_Options;
    command: string;
    result: Process.Process_Result;
    game: Workspace;
    opt: Build_Options;

    set_build_options_dc(.{do_output = false});
    out = ifx web then "build/web" else "build/desktop";
    assert(make_directory_if_it_does_not_exist(out, recursive = true));
    stage_game_notices(out, web, root = "../pxl");

    // The asset workspace runs on the host, even when compiling the game for WASM.
    array_add(*paths, "../pxl/modules");
    array_add(*paths, "../pxl/modules/PXL/web");

    for get_build_options().import_path {
        array_add(*paths, it);
    }

    cook = compiler_create_workspace("Workshop assets");
    host = get_build_options(cook);
    copy_commonly_propagated_fields(get_build_options(), *host);
    host.import_path = paths;
    host.output_path = "build";
    host.output_executable_name = "cook";
    set_build_options(host, cook);

    if !compile(cook, "assets.jai") {
        return;
    }

    command = ifx OS == .WINDOWS then "build/cook.exe" else "./build/cook";
    result = Process.run_command(command);
    assert(result.exit_code == 0, "Could not build workshop assets");
    assert(copy_file("build/workshop.pak", tprint("%/workshop.pak", out)));

    game = compiler_create_workspace("Timber & Twine");
    opt = get_build_options(game);
    copy_commonly_propagated_fields(get_build_options(), *opt);
    opt.import_path = paths;
    opt.output_path = out;
    opt.output_executable_name = "workshop";

    if web {
        for name: string.["splash", "runtime", "input", "audio", "webgl", "resources", "records"] {
            stage(tprint("../pxl/modules/PXL/web/%.js", name), tprint("%/%.js", out, name));
        }

        stage("index.html", "build/web/index.html");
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
    }
    else {
        #if OS == .WINDOWS {
            stage("../pxl/modules/SDL3/win64/SDL3.dll", "build/desktop/SDL3.dll");
        }

        #if OS == .LINUX {
            stage("../pxl/modules/SDL3/linux64/libSDL3.so.0", "build/desktop/libSDL3.so.0");
        }
    }

    set_build_options(opt, game);

    if web {
        remap_import(game, "*", "Default_Allocator", "Web_Allocator");
        compile(game, "main.jai", "build/web/pxl.wasm");
    }
    else {
        add_build_file("main.jai", game);
    }
}
