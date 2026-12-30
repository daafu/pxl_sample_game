#import "Basic";
#load "puzzle.jai";

#run {
    #import "Compiler";
    set_build_options_dc(.{do_output = false});
    check();
}

check :: () {
    b := opening_bench(42);
    b.y = landing(*b);
    assert(b.y == ROWS - 1 && settle(*b) == 1);
    b = new_bench(42);

    for 1..3 {
        seen: [cuts.count]bool;

        for 1..cuts.count {
            index := b.current.kind - 1;
            assert(!seen[index]);
            seen[index] = true;
            spawn(*b);
        }
    }

    for p: cuts {
        q := p;

        for 1..4 {
            q = turned(q);

            for c: q.cells {
                assert(c.x >= 0 && c.x < q.width && c.y >= 0 && c.y < q.height);
            }
        }

        for i: 0..q.cells.count - 1 {
            assert(q.cells[i].x == p.cells[i].x && q.cells[i].y == p.cells[i].y);
        }
    }

    b.current = turned(cuts[0]);
    b.x = 8;
    assert(!slide(*b, 1, 0));
    assert(turn(*b) && b.x == 5);
    b.y = ROWS - 1;
    assert(turn(*b) && b.y == ROWS - 4);
    b.current = cuts[1];

    for y: 12..13 {
        for x: 0..6 {
            b.board[y][x] = 3;
        }
    }

    b.board[11][0] = 2;
    b.x = 7;
    b.y = landing(*b);
    assert(b.y == 12);
    assert(settle(*b) == 2);
    assert(b.orders == 1 && b.shelves == 0 && b.score == 705);

    // The lone block above the two cleared rows survives the delivery.
    for row, y: b.board {
        for kind, x: row {
            expected := ifx y == ROWS - 1 && x == 0 then 2 else 0;
            assert(kind == expected);
        }
    }

    for seed: 1..100 {
        b = new_bench(xx seed);
        expected_blocks := 0;

        for i: 1..1000 {
            if b.full {
                break;
            }

            for j: 0..i % 4 {
                turn(*b);
            }

            slide(*b, i % 7 - 3, 0);
            b.y = landing(*b);
            assert(fits(*b, b.current, b.x, b.y) && !fits(*b, b.current, b.x, b.y + 1));
            cleared := settle(*b);
            expected_blocks += 4 - cleared * COLS;
            blocks := 0;

            for row: b.board {
                for kind: row {
                    if kind {
                        blocks += 1;
                    }
                }
            }

            assert(blocks == expected_blocks);
        }

        assert(b.full);
    }

    print("Workshop puzzle checks passed.\n");
}
