package main

import "core:strconv"
import "core:os"
import "core:fmt"
import "core:strings"
import pq "core:container/priority_queue"

// Lets see if the code I write this year is any better than last year...

main :: proc() {
	dusty_shed();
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
		fmt.printfln("part %v: %v", part, result)
	}
}

read_file :: proc(path: string, allocator := context.allocator) -> string {
	f, err := os.read_entire_file(path, allocator)
	if err != nil {
		panic(fmt.tprintf("Couldn't find file: %s", path))
	}

	return string(f)
}

iterate_lines :: proc(s: ^string) -> (result: string, ok: bool) {
	result, ok = strings.split_lines_iterator(s)
	result = strings.trim_right_space(result)
	if result == "" && strings.trim_right_space(s^) == "" {
		result, ok = "", false
	}
	return
}
