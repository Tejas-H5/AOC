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

to_runes :: proc(s: string, allocator := context.allocator) -> []rune {
	num_runes := 0
	for r in s {num_runes += 1}
	runes := make([]rune, num_runes, allocator)
	i := 0
	for r in s {
		runes[i] = r
		i += 1
	}
	return runes
}

iterate_lines :: proc(s: ^string) -> (result: string, ok: bool) {
	return strings.split_lines_iterator(s)
}
