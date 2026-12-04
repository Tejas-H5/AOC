package main

import "core:slice"
import "core:strconv"
import "core:os"
import "core:fmt"
import "core:strings"
import pq "core:container/priority_queue"

// Lets see if the code I write this year is any better than last year...

main :: proc() {
	dusty_shed()
	fulminating_farmland()
	foggy_forest()
}

dusty_shed :: proc() {
	input := read_file("./day_1.txt")
	counts := map[int]int{}
	for line in iterate_lines(&input) {
		id, _ := strconv.parse_int(line)
		if id == 0 {
			fmt.println("VAS", id, line)
		}
		counts[id] = counts[id] + 1
	}
	Part :: struct{
		id: int,
		count: int,
	}

	for part in 1..=2 {
		q: pq.Priority_Queue(Part)

		// NOTE: this would be slightly simpler if odin had closures
		part_1_comparator :: proc(a, b: Part) -> bool {
			return a.count > b.count
		}
		part_2_comparator :: proc(a, b: Part) -> bool {
			return a.count < b.count
		}
		less := part == 1 ? part_1_comparator : part_2_comparator
		pq.init(
			&q, 
			less = less,
			swap = pq.default_swap_proc(Part),
		)
		for id, count in counts {
			pq.push(&q, Part{id, count})
		}
		result := 1
		for i in 0..<3 {
			next := pq.pop(&q)
			result *= next.id
			fmt.println(next)
		}
		if part == 1 {
			assert(result == 273992372)
		} else {
			assert(result == 100606968)
		}
		fmt.printfln("part %v: %v", part, result)
	}
}

fulminating_farmland :: proc() {
	roygbv_to_idx :: proc(c: rune) -> int {
		switch c {
		case 'r': return 0;
		case 'o': return 1;
		case 'y': return 2;
		case 'g': return 3;
		case 'b': return 4;
		case 'v': return 5;
		}
		panic("WTF")
	}

	input_bytes, _ := os.read_entire_file("./day_2.txt", context.allocator)

	// TODO: figure out how to do it without the conversion from bytes -> integers
	input := strings.trim_right_space(string(input_bytes))
	num_runes := 0
	for r in input {num_runes += 1}
	targets := make([]int, num_runes)
	i := 0
	for r in input {
		targets[i] = roygbv_to_idx(r)
		i += 1
	}

	for part in 1..=2 {
		pos := 0

		if part == 2 {
			// The optimal program will put you onto a letter of one colour, then another,
			// then another, then another, etc. 
			// If you at 'r', then the most optimal program would probably look like
			// rrrrrrrrrrrrrrrrr. Eventually you will run out of rs.
			// The next best thing you can do is v, since it is furthest from 'r'.
			// Then b, g, y, o.
			// We would really just be sorting the program descending on roygbv_to_idx.
			// (Except r would be where we start, so r maps to 6 and not 0)
			slice.sort_by(targets, proc(a, b: int) -> bool {
				a, b := a, b
				if a == 0 {a += 6}
				if b == 0 {b += 6}
				return a > b
			})
		}

		for t in targets {
			target_offset_on_segment := t
			current_pos_on_segment := pos % 6
			if target_offset_on_segment <= current_pos_on_segment {
				// We are ahead of, or on this colour of tile. We need to target the next instance of this colour
				target_offset_on_segment += 6
			}
			pos += target_offset_on_segment - current_pos_on_segment
		}

		if part == 1 {
			assert(pos == 3337)
		} else {
			assert(pos == 5539)
		}
		fmt.println(pos) 
	}

}

foggy_forest :: proc() {
	file := read_file("./day_3.txt")

	tree_grid := [dynamic][]bool{}
	for line in iterate_lines(&file) {
		line := strings.trim_right_space(line)

		row := make([]bool, len(line))
		for c, i in line {
			row[i] = c == '#'
		}

		append(&tree_grid, row)
	}

	rows := len(tree_grid)
	cols := len(tree_grid[0])

	for part in 1..=2 {
		fmt.println("part", part)

		num_squares := 0
		if part == 1 {
			for row in 0..<rows {
				for col in 0..<cols {
					if tree_grid[row][col] {
						size := 1
						for row + size < rows && col + size < cols  {
							defer size += 1

							if tree_grid[row + size][col] &&
							   tree_grid[row][col + size] &&
							   tree_grid[row+size][col+size] {
								num_squares += 1
							}
						}
					}
				}
			}
		} else {
			for row in 0..<rows {
				for col in 0..<cols {
					if tree_grid[row][col] {
						for row2 in row+1..<rows {
							for col2 in col..<cols {
								if tree_grid[row2][col2] {
									// When you know the top two points, you can immediately infer
									// the other two points. Here I'm just doing a bit of a brute
									// force thing to find the second point.
									// The reason why I only need to scan points with higher row/column is because
									// a square has 4 way rotational symmetry meaning that checking the other 4 quadrants
									// will actually yield the same square 4 more times. 
									// So the naive check ends up coincidentally being the correct one.

									d_row := row2 - row
									d_col := col2 - col

									row3 := row + d_col
									col3 := col - d_row

									row4 := row2 + d_col
									col4 := col2 - d_row
									if row3 < 0 || row3 >= rows || col3 < 0 || col3 >= rows { continue }
									if row4 < 0 || row4 >= rows || col4 < 0 || col4 >= rows { continue }

									if tree_grid[row3][col3] {
										if tree_grid[row4][col4] {
											num_squares += 1
										}
									}
								}
							}
						}
					}
				}
			}
		}

		if part == 1 {
			assert(num_squares == 387)
		} else {
			assert(num_squares == 1916)
		}
		fmt.println("squares: ", num_squares)
	}
}

read_file :: proc(path: string, allocator := context.allocator) -> string {
	f, err := os.read_entire_file(path, allocator)
	if err != nil {
		panic(fmt.tprintf("Couldn't find file: %s", path))
	}

	// Allows iterate_lines to avoid having to check and remove the final newline
	text := string(f)
	suffixes := []string{"\r\n", "\n"}
	for sf in suffixes {
		if strings.ends_with(text, sf) {
			text = strings.trim_suffix(text, sf)
			break
		}
	}

	return text
}

iterate_lines :: proc(s: ^string) -> (result: string, ok: bool) {
	return strings.split_lines_iterator(s)
}
