// Sprite coordinates and controls share the 1120 x 760 logical viewport.
ink :: 0x442733;
oak :: 0x955038;
cream :: 0xffeac1;
brass :: 0xffc878;
felt :: 0x2c6557;

// Piece kinds start at one. The same colors tint the landing guide and chips.
timber :: int.[0, 0x65c6bf, 0xf4b84b, 0xb291d7, 0x95c86f, 0xe77a75, 0x709ee2, 0xec8c4c];
tiles: [timber.count]PXL.Packed_Sprite;
orders :: string.["birdhouse.png", "footstool.png", "bookcase.png"];

Button_Art :: struct {
    face: string;
    shadow: string;
    primary: bool;
}

key_art :: Button_Art.{"key.png", "key_shadow.png", false};
drop_art :: Button_Art.{"drop.png", "key_shadow.png", true};
toggle_art :: Button_Art.{"toggle.png", "toggle_shadow.png", false};
action_art :: Button_Art.{"action.png", "action_shadow.png", true};

rgb :: (v: int, alpha: float = 1) -> PXL.Color {
    return .{cast(float)(v >> 16) / 255, cast(float)((v >> 8) & 255) / 255, cast(float)(v & 255) / 255, alpha};
}

sprite :: (name: string) -> PXL.Packed_Sprite {
    image := PXL.asset_get_sprite(atlas, name);
    assert(image.spritepack != null, "Missing workshop sprite: %", name);

    return image;
}

label :: (s: string, x: float, y: float, size: float, c: int) {
    PXL.draw_text(font, s, .{x, y}, size, 1.03, rgb(c), .ALIGN_CENTER);
}

window_view :: (t: float) {
    PXL.draw_sprite(sprite("window.png"), .{-17, 131});
    star := sprite("star.png");

    for i: 0..22 {
        x := 12 + cast(float)((i * 73) % 231);
        y := 157 + cast(float)((i * 29 + 11) % 51);

        if (x >= 119 && x <= 137) || (x > 159 && x < 223 && y > 165) {
            continue;
        }

        size := ifx i % 5 then 4.0 else 8.0;
        alpha := 0.62 + 0.36 * M.sin(t * 2 + cast(float)i);
        PXL.draw_sprite(star, .{x, y, size, size}, .{1, 1, 1, alpha}, anchor = .{0.5, 0.5});
    }
}

left_column :: (state: *Game_State) {
    window_view(cast(float)PXL.time_get_current());
    label("Timber", 128, 46, 54, cream);
    label("& Twine", 128, 99, 48, brass);
    order(state);
    label("M   Sound     P   Pause", 128, 704, 21, cream);
}

order :: (using state: *Game_State) {
    PXL.draw_transform_push(.{0, 361});
    defer PXL.draw_transform_pop();
    i := bench.orders % orders.count;
    PXL.draw_sprite(sprite("order.png"), .{-7, -7});
    PXL.draw_sprite(sprite(orders[i]), .{60, 54});
    label(tprint("ORDER  No. %", bench.orders + 1), 128, 29, 19, oak);
    label(delivery[i], 128, 174, 30, ink);
    label(tprint("Full rows: % of %", bench.shelves, goal(bench.orders)), 128, 207, 20, oak);
    w := 176.0 / cast(float)goal(bench.orders);

    for j: 0..goal(bench.orders) - 1 {
        color := ifx j < bench.shelves then felt else 0xd0a16e;
        PXL.draw_rect_fill(.{40 + w * cast(float)j, 230, w - 3, 12}, rgb(color));
    }
}

ledger :: (using state: *Game_State) {
    PXL.draw_transform_push(.{0, 36});
    PXL.draw_sprite(sprite("score.png"), .{-7, -7});
    label("S C O R E", 128, 30, 20, brass);
    label(tprint("%", bench.score), 128, 77, 53, cream);
    label(tprint("Best   %", best), 128, 129, 23, cream);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{0, 228});
    PXL.draw_sprite(sprite("preview.png"), .{-7, -7});
    label("NEXT CUT", 128, 30, 20, brass);
    p := bench.next;
    tile := tiles[p.kind];

    for c: p.cells {
        x := 128 + cast(float)(2 * c.x - p.width) * 17;
        y := 108 + cast(float)(2 * c.y - p.height) * 17;
        PXL.draw_sprite(tile, .{x, y, 34, 34});
    }

    PXL.draw_transform_pop();
    PXL.draw_transform_push(.{0, 439});
    PXL.draw_sprite(sprite("keys.png"), .{-7, -7});
    label("At the bench", 128, 31, 25, brass);

    for s, i: string.["Left / Right    Move", "Up    Turn", "Down    Lower", "Space    Drop"] {
        label(s, 128, 67 + cast(float)i * 30, 20, cream);
    }

    PXL.draw_transform_pop();
}

field :: (using state: *Game_State) {
    PXL.draw_sprite(sprite("board.png"), .{-7, -7});
    PXL.draw_transform_push(.{21, 21});
    defer PXL.draw_transform_pop();

    for y: 0..ROWS - 1 {
        for x: 0..COLS - 1 {
            kind := bench.board[y][x];

            if kind {
                PXL.draw_sprite(tiles[kind], .{42 * cast(float)x, 42 * cast(float)y});
            }
        }
    }

    if !bench.full {
        end := landing(*bench);
        p := bench.current;
        tile := tiles[p.kind];
        ghost := sprite("ghost.png");

        for c: p.cells {
            x := 42 * cast(float)(bench.x + c.x);
            PXL.draw_sprite(ghost, .{x, 42 * cast(float)(end + c.y)}, rgb(timber[p.kind]));
            PXL.draw_sprite(tile, .{x, 42 * cast(float)(bench.y + c.y)});
        }
    }

    if sparkle > 0 {
        chip := sprite("chip.png");

        for chips {
            if it.kind {
                PXL.draw_sprite(chip, .{it.x, it.y}, rgb(timber[it.kind], min(sparkle * 3, 1)));
            }
        }
    }

    if toast > 0 && mode == .PLAY {
        text := ifx celebrate then "Order filled!  +300" else "Shelf complete!";
        PXL.draw_rect_fill(.{57, 116, 264, 44}, rgb(ink, 0.94));
        label(text, 189, 138, 24, brass);
    }
}

control :: (r: PXL.Rect, s: string, using art: Button_Art) {
    PXL.draw_transform_push(.{r.x, r.y});
    defer PXL.draw_transform_pop();
    pointer, valid := PXL.draw_transform_point_inverse(PXL.input_mouse_pos());
    hot := valid && pointer.x >= 0 && pointer.x < r.w && pointer.y >= 0 && pointer.y < r.h;
    y := ifx hot && PXL.input_mouse_down(.LEFT) then 4.0 else 0.0;
    PXL.draw_sprite(sprite(shadow), .{0, 0, r.w, r.h});
    PXL.draw_sprite(sprite(face), .{0, y, r.w, r.h});

    if hot {
        PXL.draw_rect_fill(.{5, y + 6, r.w - 10, r.h - 16}, rgb(cream, 0.15));
    }

    label(s, r.w / 2, y + r.h / 2 - 1, ifx primary then 24.0 else 21.0, ifx primary then cream else ink);
}

paint :: (using state: *Game_State) {
    PXL.draw_clear(rgb(ink));

    if mode == .LOADING {
        return;
    }

    // Cache the frequently drawn tiles once per game library, after the pack is ready.
    if !tiles[1].spritepack {
        for i: 1..tiles.count - 1 {
            tiles[i] = sprite(tprint("tile_%.png", i));
        }
    }

    PXL.draw_sprite(sprite("workshop.png"), .{0, 0});
    PXL.draw_transform_push(.{46, 0});
    left_column(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{818, 0});
    ledger(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{350, 33});
    field(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(toolbar_origin);

    for s, i: string.["Left", "Right", "Turn", "Down", "Drop"] {
        control(button(i), s, ifx i == 4 then drop_art else key_art);
    }

    control(mute_box, ifx muted then "Unmute" else "Mute", toggle_art);
    control(pause_box, ifx mode == .PLAY then "Pause" else ifx mode == .PAUSED then "Resume" else "Play", toggle_art);
    PXL.draw_transform_pop();

    if mode != .PLAY {
        title: string;
        prompt: string;
        hint: string;

        PXL.draw_transform_push(dialog_origin);
        defer PXL.draw_transform_pop();
        PXL.draw_sprite(sprite("dialog.png"), .{-7, -7});
        title = "First shift";
        prompt = "Start work";
        hint = "Fill rows to craft each order.";

        if mode == .PAUSED {
            title = "Tea break";
            prompt = "Resume";
            hint = "Your bench is waiting.";
        }
        else if mode == .OVER {
            title = "Bench full";
            prompt = "New shift";
            hint = tprint("% orders   /   % points", bench.orders, bench.score);
        }

        label(title, 170, 46, 39, ink);
        label(hint, 170, 88, 22, oak);
        label("Space or tap below", 170, 115, 18, oak);
        control(action_box, prompt, action_art);
    }
}
