#import "Basic";
#load "puzzle.jai";

#run {
    #import "Compiler";
    set_build_options_dc(.{do_output = false});
    check();
}

check :: () {
    b := new_bench(42);

    for kind: 1..cuts.count {
        p := cut(kind);
        q := p;

        for 1..4 {
            q = turned(q);

            for i: 0..q.count - 1 {
                c := q.cells[i];
                assert(c.x >= 0 && c.x < q.width && c.y >= 0 && c.y < q.height);
            }
        }

        for i: 0..q.count - 1 {
            assert(q.cells[i].x == p.cells[i].x && q.cells[i].y == p.cells[i].y);
        }
    }

    b.current = turned(cut(3));
    b.x = 8;
    assert(!slide(*b, 1, 0));
    assert(turn(*b) && b.x == 6);
    b.current = turned(cut(1));

    for y: 12..13 {
        for x: 0..7 {
            b.board[y][x] = 3;
        }
    }

    b.board[11][0] = 2;
    b.x = 8;
    b.y = landing(*b);
    assert(b.y == 12);
    assert(settle(*b) == 2);
    assert(b.orders == 1 && b.shelves == 0 && b.score == 705);

    for b.board {
        for it {
            assert(!it);
        }
    }

    for seed: 1..100 {
        b = new_bench(xx seed);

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
            settle(*b);
        }

        assert(b.full);
    }

    print("Workshop puzzle checks passed.\n");
}
