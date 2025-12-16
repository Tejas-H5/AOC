package main

import "core:fmt"
import "core:os/os2"
import "core:strings"
import "core:strconv"
import "core:math"
import "core:slice"
import "core:bytes"

read_file :: proc(path: string) -> string {
	f, err := os2.read_entire_file(path, context.temp_allocator)
	if err != nil {
		panic(fmt.tprintf("Couldn't find file: %s", path))
	}

	return string(f)
}

Day :: enum {
	// No assists:

	Day1,
	Day2,
	Day3,
	Day4,
	Day5,
	Day6,
	Day7,
	Day8,
	Day9,

	// Somewhat assisted:

	Day10, // Part2 - reddit - https://www.reddit.com/r/adventofcode/comments/1pk87hl/2025_day_10_part_2_bifurcate_your_way_to_victory/
	Day11, // Needed assist from odin discord because I was using map wrong xDDD
	Day12, // Cheesed. Did not actually implement packing, as I spoiled it for myself that I did not have to
}

days : bit_set[Day] = {
	.Day10,
}

read_digit :: proc(char: byte) -> int {
	return int(char - '0')
}

get_all_lines_uniform_width :: proc(text: string) -> ([]string, int) {
	line_width := 0
	lines := make([dynamic]string, context.temp_allocator)
	iter := text
	for line in strings.split_lines_iterator(&iter) {
		if len(line) == 0 do continue

		if line_width == 0 {
			line_width = len(line)
		} else {
			assert(len(line) == line_width)
		}

		append(&lines, line)
	}

	return lines[:], line_width
}

copy_lines_to_writeable_output :: proc(lines: []string) -> [][]u8 {
	output := make([][]u8, len(lines))
	for i in 0..<len(lines) {
		line := lines[i]
		copy := make([]u8, len(line))
		for i in 0..<len(line) {
			copy[i] = line[i]
		}
		output[i] = copy
	}
	return output
}

main :: proc() {
	// day 1: https://adventofcode.com/2025/day/1
	if .Day1 in days {
		fmt.println("--- DAY 1 ---")

		example_1 := strings.trim_space(`
L68
L30
R48
L5
R60
L55
L1
L99
R14
L82
`)

		example_2 := strings.trim_space(`
L50
L100
L100
L100
`)

		example_3 := strings.trim_space(`
L49
L200
L200
L200
`)

		text := read_file("./day1.txt")

		// part 1
		{
			iter := text
			current_pos := 50
			password := 0
			for line in strings.split_iterator(&iter, "\n") {
				line := line

				line = strings.trim_space(line)

				direction := strings.starts_with(line, "R") ? 1 : -1
				turns, _ := strconv.parse_int(line[1:])
				current_pos += turns * direction

				if abs(current_pos) % 100 == 0 {
					password += 1
				}
			}

			// 1023
			fmt.printfln("The password is %v", password)
		}

		// part 2
		if false {
			iter := text
			current_pos := 50
			password := 0

			on_zero := current_pos == 0
			for line in strings.split_iterator(&iter, "\n") {
				line := line

				line = strings.trim_space(line)

				direction := strings.starts_with(line, "R") ? 1 : -1
				turns, _ := strconv.parse_int(line[1:])

				current_pos += turns * direction

				times_hit_zero := 0

				if current_pos >= 100 {
					for current_pos >= 100 {
						current_pos -= 100
						times_hit_zero += 1
					}
				} else if current_pos < 0 {
					for current_pos < 0 {
						current_pos += 100

						if on_zero && (-current_pos % 100) != 0 {
							on_zero = false
						} else {
							times_hit_zero += 1
						}
					}
				} else if current_pos == 0 && turns != 0 {
					times_hit_zero += 1
				}

				on_zero = current_pos == 0

				password += times_hit_zero

				// fmt.printfln("%v, %v, %v", turns * direction, current_pos, times_hit_zero)
			}

			// 5791 [wrong]
			// bruh. I need to leave my ego at the door, maybe.
			fmt.printfln("The actual password is %v", password)
		}


		// Part 2 (take 2)
		{
			iter := text
			current_pos := 50
			password := 0

			for line in strings.split_iterator(&iter, "\n") {
				line := line

				line = strings.trim_space(line)

				direction := strings.starts_with(line, "R") ? 1 : -1
				turns, _ := strconv.parse_int(line[1:])

				// NOTE: probably another optimization is to compact a very long list of turns 
				// into three or four left/right turns very close to INT_MIN/INT_MAX, and then
				// put that list into here. Completely overkill and not needed for this puzzle input

				// even this optimization here was not needed.
				password += turns / 100
				turns = turns % 100

				for turns > 0 {
					if direction > 0 {
						current_pos += 1
						if current_pos >= 100 {
							current_pos = 0
						}
						turns -= 1
					} else {
						current_pos -= 1
						if current_pos < 0 {
							current_pos = 99
						}
						turns -= 1
					}

					if current_pos == 0 {
						password += 1
					}
				}
			}

			// 5899
			fmt.printfln("The actual password is %v", password)
		}
	}

	// day 2 https://adventofcode.com/2025/day/2
	if .Day2 in days {
		fmt.println("--- DAY 2 ---")

		example := strings.trim_space(`11-22,95-115,998-1012,1188511880-1188511890,222220-222224,1698522-1698528,446443-446449,38593856-38593862,565653-565659,824824821-824824827,2121212118-2121212124`)

		text := read_file("./day2.txt")

		invalid_ids_sum := 0

		iter := text
		for range in strings.split_iterator(&iter, ",") {
			range := range
			start_str, _ := strings.split_iterator(&range, "-")
			end_str, _   := strings.split_iterator(&range, "-")

			start, _ := strconv.parse_int(start_str)
			end, _   := strconv.parse_int(end_str)
	
			is_invalid_sequence :: proc(str: string, size: int) -> bool {
				if len(str) % size != 0 {
					return false
				}

				windowSize := len(str) / size
				for i := 0; i < windowSize; i += 1 {
					for j := windowSize + i; j < len(str); j += windowSize {
						if str[i] != str[j] {
							return false
						}
					}
				}

				return true
			}

			is_invalid_id_part_1 :: proc(num: int) -> bool {
				str := fmt.tprintf("%i", num)
				return is_invalid_sequence(str, 2)
			}

			is_invalid_id_part_2 :: proc(num: int) -> bool {
				str := fmt.tprintf("%i", num)

				for repeatCount in 2..=len(str) {
					if is_invalid_sequence(str, repeatCount) {
						return true
					}
				}

				return false
			}

			is_invalid_id :: is_invalid_id_part_2
			for num in start..=end {
				if is_invalid_id(num) {
					// fmt.printfln("Invalid id found: %i", num)
					invalid_ids_sum += num
				}
			}
		}

		// Part 1: 19128774598
		// Part 2: 21917419849 [wrong]
		// Part 2 try 2: 21932258645

		fmt.printfln("Invalid ids sum: %i", invalid_ids_sum)
	}


	// day 3 https://adventofcode.com/2025/day/3
	if .Day3 in  days {
		fmt.println("--- DAY 3 ---")

		example := strings.trim_space(`
987654321111111
811111111111119
234234234234278
818181911112111
`)

		text := read_file("./day3.txt")

		total_joltage := 0
		iter := text
		joltage_buffer_part_2 := make([]int, 12)

		for line in strings.split_iterator(&iter, "\n") {
			line := line
			line = strings.trim_space(line)
			if (len(line) == 0) {
				continue
			}

			get_val :: proc(line: string, i: int) -> int {
				return read_digit(line[i])
			}

			get_best_joltage :: proc(line: string, idx_from: int, idx_to: int) -> int {
				idx := idx_from
				val := get_val(line, idx)
				for i in (idx_from + 1)..<idx_to {
					val_i := get_val(line, i)
					if val_i > val {
						val = val_i
						idx = i
					}
				}
				return idx
			}

			count := len(joltage_buffer_part_2)
			next_idx_start := 0
			for i in 0..<count {
				reserved_idx_start := len(line) - count + i + 1
				idx := get_best_joltage(line, next_idx_start, reserved_idx_start)
				joltage_buffer_part_2[i] = idx
				next_idx_start = idx + 1
			}

			pow_of_10 := count - 1
			this_joltage := 0
			for idx in joltage_buffer_part_2 {
				val := get_val(line, idx)
				for i in 0..<pow_of_10 {
					val *= 10
				}
				pow_of_10 -= 1
				this_joltage += val
			}
			// fmt.printfln("%v -> %v %v", line, joltage_buffer_part_2, this_joltage)

			total_joltage += this_joltage
		}

		// Part 1: 357 (oops we forgot to load in the file)
		// Part 1 (take 2): 17144
		// Part 2: 170371185255900
		fmt.printfln("total joltage: %i", total_joltage)
	}

	// day 4 https://adventofcode.com/2025/day/4
	if .Day4 in  days {

		fmt.println("--- DAY 4 ---")

		example := strings.trim_space(`
..xx.xx@x.
x@@.@.@.@@
@@@@@.x.@@
@.@@@@..@.
x@.@@@@.@x
.@@@@@@@.@
.@.@.@.@@@
x.@@@.@@@@
.@@@@@@@@.
x.x.@@@.x.
`)

		text := read_file("./day4.txt")

		Grid :: struct {
			data: [dynamic]bool,
			width: int,
			height: int,
		}

		grid := Grid{}
		grid.data = make([dynamic]bool, context.temp_allocator)

		iter := text
		for line in strings.split_iterator(&iter, "\n") {
			line := line
			line = strings.trim_space(line)

			if grid.width == 0 {
				grid.width = len(line)
			} else {
				assert(grid.width == len(line), "Lines were not consistently sized!")
			}

			for char in line {
				val := true
				if char == '.' {
					val = false
				}

				append(&grid.data, val)
			}

			grid.height += 1
		}

		get_idx :: proc(grid: Grid, x, y: int) -> int {
			return x + y * grid.width
		}

		bounds_check :: proc(grid: Grid, x, y: int) -> bool {
			if x < 0            do return false
			if x >= grid.width  do return false
			if y < 0            do return false
			if y >= grid.height do return false
			return true
		}

		surroundings_count :: proc(grid: Grid, x, y: int) -> int {
			result := 0

			for i in -1..=1 {
				for j in -1..=1 {
					if i == 0 && j == 0 do continue

					x2, y2 := x + i, y + j
					if !bounds_check(grid, x2, y2) do continue

					idx := get_idx(grid, x2, y2)

					if grid.data[idx] {
						result += 1
					}
				}
			}

			return result
		}

		total_removed := 0

		next_grid_state := make([]bool, len(grid.data), context.temp_allocator)


		removed_some := true
		for removed_some {
			removed_some = false
			for x in 0..<grid.width {
				for y in 0..<grid.height {
					idx := get_idx(grid, x, y)

					if !grid.data[idx] {
						next_grid_state[idx] = false
					} else {
						count := surroundings_count(grid, x, y)
						if count < 4 {
							next_grid_state[idx] = false
							total_removed += 1
							removed_some = true
						} else {
							next_grid_state[idx] = true
						}
					}
				}
			}

			for val, i in next_grid_state {
				grid.data[i] = val
			}
		}

		// Part 1: 1356 (apparently this is correct for someone else ??? I think Im being fkd with)
		// Part 1 (take 2): 1367 - we didn't read in the correct length for each line, because a carriage return at the end?? xDD
		// Part 2: 9144
		fmt.printfln("total num accessible rolls: %v", total_removed)
	}

	// day 5 https://adventofcode.com/2025/day/5
	if .Day5 in  days {
		fmt.println("--- DAY 5 ---")

		example := strings.trim_space(`
3-5
10-14
16-20
12-18

1
5
8
11
17
32
`)

		text := read_file("./day5.txt")

		Range :: struct {
			start: int,
			end: int
		}

		ranges := make([dynamic]Range, context.temp_allocator)
		ingredients := make([dynamic]int, context.temp_allocator)
		
		PARSING_RANGES :: 0
		PARSING_INGREDIENTS :: 1

		state := PARSING_RANGES

		iter := text
		for line in strings.split_lines_iterator(&iter) {
			if len(line) == 0 {
				state += 1
				continue
			}

			if state == PARSING_RANGES {
				range_strs := strings.split_n(line, "-", 2)
				defer delete(range_strs)

				range := Range{}
				range.start, _ = strconv.parse_int(range_strs[0])
				range.end, _ = strconv.parse_int(range_strs[1])
				append(&ranges, range)
			} else {
				id, _ := strconv.parse_int(line)
				append(&ingredients, id)
			}
		}

		in_range :: proc(ranges: [dynamic]Range, id: int) -> bool {
			for range in ranges {
				if range.start <= id && id <= range.end {
					return true
				}
			}
			return false
		}

		part_1 :: false

		if part_1 {
			num_fresh := 0
			for id in ingredients {
				if in_range(ranges, id) {
					num_fresh += 1
				}
			}

			fmt.println("num fresh:", num_fresh)
		} else {
			slice.sort_by(ranges[:], proc (a, b: Range) -> bool {
				return a.start < b.start
			})

			// coalesce overlapping ranges
			ranges_filtered := make([dynamic]Range, context.temp_allocator)
			append(&ranges_filtered, ranges[0])
			prev := &ranges[0]
			for i in 1..<len(ranges) {
				curr := ranges[i]

				if curr.start <= prev.end {
					prev.end = max(curr.end, prev.end)
				} else {
					append(&ranges_filtered, curr)
					prev = &ranges_filtered[len(ranges_filtered) - 1]
				}
			}

			// fmt.println(ranges_filtered)

			num_fresh := 0
			for range in ranges_filtered {
				num_fresh += range.end - range.start + 1
			}
			// fmt.println("num fresh all ranges: ", num_fresh)
		}
	}


	// day 6 https://adventofcode.com/2025/day/6
	if .Day6 in  days {
		fmt.println("--- DAY 6 ---")

		example := `
123 328  51 64 
 45 64  387 23 
  6 98  215 314
*   +   *   +  `[1:]

		Operation :: enum { Add, Multiply }
		
		text := read_file("./day6.txt")

		part_1 :: true

		if part_1 {

			Problem :: struct {
				values: [dynamic]int,
				op: Operation,
			}

			problems := make([dynamic]Problem, context.temp_allocator)

			total_num_terms := 0

			iter := text
			for line in strings.split_lines_iterator(&iter) {
				iter := line

				problem_idx := 0
				for value in strings.split_iterator(&iter, " ") {
					value := value
					value = strings.trim_space(value)
					if len(value) == 0 do continue

					assert(problem_idx <= len(problems))
					if problem_idx == len(problems) {
						append(&problems, Problem{})
					}
					problem := &problems[problem_idx]

					if value[0] == '+' {
						problem.op = .Add
					} else if value[0] == '*' {
						problem.op = .Multiply
					} else {
						num, _ := strconv.parse_int(value)
						append(&problem.values, num)
					}

					problem_idx += 1
				}

				if total_num_terms == 0 {
					total_num_terms = problem_idx
				} else {
					assert(problem_idx == total_num_terms, "Lines had different number of stuff on them")
				}
			}

			sum := 0
			for problem in problems {
				result := 0

				switch problem.op {
				case .Add:
					for val in problem.values {
						result += val
					}
				case .Multiply:
					result = 1
					for val in problem.values {
						result *= val
					}
				}

				sum += result
			}

			// Part 1: 6725216329103
			fmt.println(sum)
		} else {

			lines, line_width := get_all_lines_uniform_width(text)

			next_start := 0

			is_blank_column :: proc(strings: []string, width: int, pos: int) -> bool {
				if pos >= width {
					return true
				}

				for line in strings {
					if line[pos] != ' ' {
						return false
					}
				}
				return true
			}

			start := 0
			sum := 0

			for next_start in 0..= line_width {
				if !is_blank_column(lines[:], line_width, next_start) {
					continue
				}

				block_width := next_start - start

				op: Operation

				// figure out the operator
				{
					operator_line := lines[len(lines) - 1]
					for i in start..<next_start {
						c := operator_line[i]
						if c != ' ' {
							if c == '+' {
								op = .Add
							} else if c == '*' {
								op = .Multiply
							}
							break
						}
					}
				}

				num_values := 0
				values := make([]int, block_width, context.temp_allocator)

				// figure out the values
				{
					read_digit_column :: proc(lines: []string, col: int) -> int {
						total := 0
						for row in 0..<len(lines) - 1 {
							line := lines[row]
							char := line[col]

							if char != ' ' {
								x := read_digit(char)
								total *= 10
								total += x
							}
						}

						return total
					}

					for i in start..<next_start {
						values[num_values] = read_digit_column(lines[:], i)
						// fmt.println(values[num_values])
						num_values += 1
					}

				}

				// compute the sum/product
				result := 0
				{
					switch op {
					case .Add:
						// fmt.print("+")
						for i in 0..<num_values {
							// fmt.print(values[i], " ")
							result += values[i]
						}
					case .Multiply:
						result = 1
						// fmt.print("*")
						for i in 0..<num_values {
							// fmt.print(values[i], " ")
							result *= values[i]
						}
					}
				}

				// fmt.print("result", "\n")
				sum += result

				start = next_start + 1

				// fmt.println(op)
			}

			// Part 2: 10600728112865
			fmt.println(sum)
		}
	}

	if .Day7 in  days {
		fmt.println("--- DAY 7 ---")

		example := strings.trim_space(`
.......S.......
...............
.......^.......
...............
......^.^......
...............
.....^.^.^.....
...............
....^.^...^....
...............
...^.^...^.^...
...............
..^...^.....^..
...............
.^.^.^.^.^...^.
...............
`)

		text := read_file("./day7.txt")

		lines, line_width := get_all_lines_uniform_width(text)

		top_line := lines[0]
		start_idx := strings.index_byte(lines[0], 'S')

		Tachyon_Beam :: struct {
			idx:   int,
			count: int, // there may actually be multiple beams at the same index, due to timeline splitting!
		}

		// Simulate the beams
		tachyon_beams := make([dynamic]Tachyon_Beam)
		append(&tachyon_beams, Tachyon_Beam{ idx = start_idx, count = 1 })

		add_tachyon_beam :: proc(tachyon_beams: ^[dynamic]Tachyon_Beam, beam_pos: int, count: int) {
			found := false
			for i in 0..<len(tachyon_beams) {
				if tachyon_beams[i].idx == beam_pos {
					found = true
					tachyon_beams[i].count += count
					break
				}
			}

			if !found {
				append(tachyon_beams, Tachyon_Beam{ idx = beam_pos, count = count })
			}
		}

		split_count := 0

		output := copy_lines_to_writeable_output(lines)
		for i in 0..<len(output) {
			line := output[i]

			for j := 0; j < len(tachyon_beams); j += 1 {
				tb := tachyon_beams[j]
				if line[tb.idx] == '^' {
					unordered_remove(&tachyon_beams, j)
					j -= 1
					add_tachyon_beam(&tachyon_beams, tb.idx - 1, tb.count)
					add_tachyon_beam(&tachyon_beams, tb.idx + 1, tb.count)
					split_count += 1
					continue
				}

				line[tb.idx] = '|'
			}

			fmt.println(string(line))
		}

		timeline_count := 0
		for tb in tachyon_beams {
			timeline_count += tb.count
		}

		// Looks like this is one of those times where I have arrived at 
		// something very close to the correct solution.

		// 1667
		fmt.println("split count:", split_count)
		// 62943905501815
		fmt.println("timeline count:", timeline_count)
	}

	// Day 8 must have been a weekend ... 
	if .Day8 in  days {
		fmt.println("--- DAY 8 ---")

		// to make sure finding the shortest connections is actually working.
		testcase := strings.trim_space(`
0,0,4
0,0,2
0,0,1
0,0,3
`)

		example := strings.trim_space(`
162,817,812
57,618,57
906,360,560
592,479,940
352,342,300
466,668,158
542,29,236
431,825,988
739,650,466
52,470,668
216,146,977
819,987,18
117,168,530
805,96,715
346,949,466
970,615,88
941,993,340
862,61,35
984,92,344
425,690,689
`)

		// Part 2 wants us to keep going till we have connected EVERYTHING. 
		// But I did part 1 in 2 parts with a queue, and I dont want to refactor the code. 
		// Instead, I will pick a sufficiently high number, and then break as soon as we have 
		// exactly 1 circuit with all the boxes. 
		num_connections_to_make := 10000
		text := read_file("./day8.txt")

		Junction_Box :: struct {
			id: int,
			x: int,
			y: int,
			z: int,
			
			// Finally. A valid usecase for union-find ...
			circuit_id: int,
		}

		junction_boxes := make([dynamic]Junction_Box)

		iter := text
		for line in strings.split_lines_iterator(&iter) {
			line := line
			x_str, _ := strings.split_iterator(&line, ",")
			y_str, _ := strings.split_iterator(&line, ",")
			z_str, _ := strings.split_iterator(&line, ",")

			x, _ := strconv.parse_int(x_str)
			y, _ := strconv.parse_int(y_str)
			z, _ := strconv.parse_int(z_str)

			append(&junction_boxes, Junction_Box{ x = x, y = y, z = z })
		}
		for &b, i in junction_boxes {
			b.id = i
			b.circuit_id = -1
		}

		get_distance :: proc(a, b: Junction_Box) -> f32 {
			dx := f32(a.x - b.x)
			dy := f32(a.y - b.y)
			dz := f32(a.z - b.z)
			return math.sqrt(dx*dx + dy*dy + dz*dz)
		}

		Junction_Box_Connection :: struct {
			from_idx: int,
			to_idx:   int,
			distance: f32,
		}

		Junction_Box_Connection_Queue :: struct {
			shortest_connections: []Junction_Box_Connection,
			i: int,
		}

		queue := Junction_Box_Connection_Queue{}
		// Figure out the first 1000 shortest connections
		{
			queue.shortest_connections = make([]Junction_Box_Connection, num_connections_to_make)
			for &c in queue.shortest_connections {
				c.distance = math.INF_F32
			}
			queue.i = len(queue.shortest_connections) - 1

			enqueue_connection :: proc(q: ^Junction_Box_Connection_Queue, con: Junction_Box_Connection) {
				if q.i == len(q.shortest_connections) - 1 {
					q.shortest_connections[q.i] = con
					q.i -= 1
					return
				} 

				i_curr := q.i

				if q.i == 0 {
					if q.shortest_connections[0].distance <= con.distance {
						// new connection distance was higher than our worst distance. dont bother enqueuing it
						return
					} else {
						q.shortest_connections[0] = con
					}
				} else if q.i < len(q.shortest_connections) - 1 {
					q.shortest_connections[q.i] = con
					q.i -= 1
				} else {
					assert(false)
				}

				for i_curr < len(q.shortest_connections) - 1 && q.shortest_connections[i_curr + 1].distance > con.distance {
					slice.swap(q.shortest_connections, i_curr, i_curr + 1)
					i_curr += 1
				}
			}

			for b1_idx in 0..<len(junction_boxes) {
				for b2_idx in b1_idx+1..<len(junction_boxes) {
					b1 := junction_boxes[b1_idx]
					b2 := junction_boxes[b2_idx]
					dist := get_distance(b1, b2)
					connection := Junction_Box_Connection{ 
						from_idx = b1_idx, 
						to_idx   =  b2_idx, 
						distance = dist 
					}
					enqueue_connection(&queue, connection)
				}
			}
			
			if false { 
				fmt.println("count:", len(queue.shortest_connections))
				for con in queue.shortest_connections {
					fmt.println(con)
				}
			}
		}

		// Let's figure out which circuits we have. Do we finally get to use Union-find, several years after learning about it as part of a CS degree?
		{
			Circuit :: struct {
				boxes: [dynamic]^Junction_Box,
				id: int,
				printed: bool,
				deleted: bool
			}

			circuits := make([]^Circuit, len(queue.shortest_connections))
			for i in 0..<len(circuits) {
				circuits[i] = new(Circuit)
				circuits[i].id = i
			}

			add_to_circuit :: proc(circuits: []^Circuit, box: ^Junction_Box, id: int) {
				if box.circuit_id != -1 {
					assert(circuits[box.circuit_id].deleted)
				}
				box.circuit_id = id

				_, found := slice.linear_search(circuits[id].boxes[:], box)
				assert(!found)
				append(&circuits[id].boxes, box)
			}

			fmt.println("shortest connections: ", len(queue.shortest_connections))

			next_circuit_id := 0
			count := 0
			#reverse for con, i in queue.shortest_connections {
				from := &junction_boxes[con.from_idx]
				to   := &junction_boxes[con.to_idx]

				if from.circuit_id == -1 {
					if to.circuit_id == -1 {
						add_to_circuit(circuits, from, next_circuit_id)
						add_to_circuit(circuits, to, next_circuit_id)
						next_circuit_id += 1
					} else {
						to_circuit := circuits[to.circuit_id]
						assert(!to_circuit.deleted)
						add_to_circuit(circuits, from, to.circuit_id)
					}
				} else {
					if to.circuit_id == -1 {
						from_circuit := circuits[from.circuit_id]
						assert(!from_circuit.deleted)
						add_to_circuit(circuits, to, from.circuit_id)
					} else {
						// merge 'from' into 'to'.
						// That is, if they are both really in different circuits

						from_circuit := circuits[from.circuit_id]
						to_circuit   := circuits[to.circuit_id]

						assert(!from_circuit.deleted)
						assert(!to_circuit.deleted)

						if from_circuit != to_circuit {
							circuits[from.circuit_id].deleted = true
							for box in from_circuit.boxes {
								add_to_circuit(circuits, box, to.circuit_id)
							}
							for i in 0..<len(circuits) {
								if circuits[i] == from_circuit {
									circuits[i] = to_circuit
								}
							}
							circuits[from.circuit_id] = circuits[to.circuit_id]
						}
					}
				}

				count += 1
				from_circuit := circuits[from.circuit_id]
				if len(from_circuit.boxes) == len(junction_boxes) {
					fmt.println("We need precicely ", count, "connections to connect all junction boxes")
					product_of_last_two_x_coords := from.x * to.x
					// Part 2: product_of_last_two_x_coords 114901382 11122 10331 (wrong!!) (we had 1 circuit, but that circuit only had 998 instead of 1000, I didnt realize)
					// Part 2 (Take 2) We need precicely  6843 connections to connect all junction boxes
					// product_of_last_two_x_coords 6844224 6632 1032
					fmt.println("product_of_last_two_x_coords", product_of_last_two_x_coords, from.x, to.x)
					break
				}
			}

			slice.sort_by(circuits, proc (a, b: ^Circuit) -> bool {
				return len(a.boxes) > len(b.boxes)
			})

			total := 1
			num_printed := 0
			for c in circuits {
				if c.printed do continue
				if len(c.boxes) == 0 do continue
				c.printed = true
				
				fmt.println(len(c.boxes))
				total *= len(c.boxes)
				num_printed += 1
				if num_printed == 3 {
					break
				}
			}
			if num_printed < 3 {
				fmt.println("Only printed", num_printed, "this time!")
			}

			// Part 1: 4574296. Did all this hard work and forgot to dedupe at the end ...
			// Part 1 (Take 2): 1882440. Still wrong ...
			// Part 1: (Take 3): 131580. I did not switch over all instances of the circuit I was deleting. sad.
			fmt.println("Product of three largest circuits: ", total)
			fmt.println("total boxes", len(junction_boxes))
			fmt.println("total connections", len(queue.shortest_connections))
		}
	}

	if .Day9 in  days {
		fmt.println("--- DAY 9 ---")

		example := strings.trim_space(`
7,1
11,1
11,7
9,7
9,5
2,5
2,3
7,3
`)

		text := read_file("./day9.txt")

		Tile :: struct { x: int, y: int }

		tiles := make([dynamic]Tile)

		iter := text
		for line in strings.split_lines_iterator(&iter) {
			line := line
			x_str, _ := strings.split_iterator(&line, ",")
			y_str, _ := strings.split_iterator(&line, ",")

			x, _ := strconv.parse_int(x_str)
			y, _ := strconv.parse_int(y_str)

			append(&tiles, Tile{ x = x, y = y })
		}

		Rectangle :: struct {
			p0: Tile,
			p1: Tile,
		}

		max_area := 0
		max_rect: Rectangle

		get_area :: proc(r: Rectangle) -> int {
			return (abs(r.p0.x - r.p1.x) + 1) * (abs(r.p0.y - r.p1.y) + 1)
		}

		// #----#
		// |----| // no overlap
		//  |--| // overlap
		ranges_overlap :: proc(a1, a2, b1, b2: int) -> bool {
			a1, a2 := min(a1, a2), max(a1, a2)
			b1, b2 := min(b1, b2), max(b1, b2)

			return !(a2 <= b1 || b2 <= a1)
		}

		// assert(!ranges_overlap(0, 1, 1, 2))
		// assert(!ranges_overlap(1, 2, 0, 1))
		// assert(ranges_overlap(0, 2, 1, 3))
		// assert(ranges_overlap(1, 3, 0, 2))

		line_segment_intersects_rect :: proc(r: Rectangle, p0, p1: Tile) -> bool {
			min_x := min(r.p0.x, r.p1.x)
			min_y := min(r.p0.y, r.p1.y)
			max_x := max(r.p0.x, r.p1.x)
			max_y := max(r.p0.y, r.p1.y)

			if p0.x != p1.x && p0.y != p1.y {
				fmt.println(p0, p1)
				panic("The points did not make a straight line")
			}

			return ranges_overlap(min_x, max_x, p0.x, p1.x) &&
				   ranges_overlap(min_y, max_y, p0.y, p1.y)
		}

		part_2 :: true

		for i in 0..<len(tiles) {
			for j in i+1..<len(tiles) {
				rect := Rectangle {
					p0 = tiles[i],
					p1 = tiles[j],
				}

				found_intersection := false
				for k in 0..<len(tiles) {
					p0 := tiles[k]
					p1 := tiles[(k + 1) % len(tiles)]

					if line_segment_intersects_rect(rect, p0, p1) {
						// fmt.println(rect, "intersected with", p0, p1)
						found_intersection = true
						break
					}
				}

				if found_intersection {
					continue
				}

				area := get_area(rect)
				if area > max_area {
					max_area = area
					max_rect = rect
				}
			}
		}

		// Part 1: 9592046565 (wrong. because abs(r.p0.x - r.p1.x) * abs(r.p1.x - r.p1.y); is subtly wrong - one off error)
		// Part 1(take 2): 9592340350 (wrong. we were reading day 8 input data xDDD)
		// Part 1(take 3): 5982802473 (wrong. various typos in area fn. ...) Im getting ip banned fr fr.
		// Part 1(take 4): 4790063600 
		// Part 2:         1516172795
		fmt.println("Largest rect: ", max_rect, "area of", max_area)
	}

	if .Day10 in days {
		fmt.println("--- DAY 10 ---")

		example := strings.trim_space(`
[.##.] (3) (1,3) (2) (2,3) (0,2) (0,1) {3,5,4,7}
[...#.] (0,2,3,4) (2,3) (0,4) (0,1,2) (1,2,3,4) {7,5,12,7,2}
[.###.#] (0,1,2,3,4) (0,3,4) (0,1,2,4,5) (1,2) {10,11,11,5,10,5}
`)
// [.##.] (3) (1,3) (2) (2,3) (0,2) (0,1) {3,5,4,7}
// [...#.] (0,2,3,4) (2,3) (0,4) (0,1,2) (1,2,3,4) {7,5,12,7,2}
// [.###.#] (0,1,2,3,4) (0,3,4) (0,1,2,4,5) (1,2) {10,11,11,5,10,5}
// [##.##.#.#] (0,1,2,4,5,6,8) (0,2,5,8) (0,4,5,7,8) (1,2) (0,3,4,5,7,8) (1,4,8) (0,4,6,8) (0,1,3,4,5,6,7,8) (1,3,4,5,7) (1,2,3,5,6,7) (0,1,3,5) {58,69,34,47,68,71,40,40,58}

		text := read_file("./day10.txt")

		Machine :: struct {
			wanted_indicator_lights: []bool, // bit set ?? Will try without it, come back and fix it later
			buttons:          []Button,
			wanted_joltages: []int,
		}

		Button :: struct {
			light_indices: []int,
			id: int,
		}

		machines := make([dynamic]Machine)

		// max_buttons := 0

		iter := text
		for line in strings.split_lines_iterator(&iter) {
			specs: Machine

			// indicator_lights
			{
				start := strings.index(line, "[")
				end   := strings.index(line, "]")
				wanted_indicators_str := line[start+1:end]

				specs.wanted_indicator_lights = make([]bool, len(wanted_indicators_str))
				for i in 0..<len(wanted_indicators_str) {
					char := wanted_indicators_str[i]
					specs.wanted_indicator_lights[i] = char == '#'
				}
			}

			// buttons
			{
				start := strings.index(line, "(")
				end   := strings.last_index(line, ")")
				buttons_list_str := line[start:end+1]

				iter := buttons_list_str
				buttons := make([dynamic]Button)
				for button_str in strings.split_iterator(&iter, " ") {
					button_str := button_str[1:len(button_str)-1]
					button: Button
					light_indices := make([dynamic]int)
					for idx_str in strings.split_iterator(&button_str, ",") {
						idx, _ := strconv.parse_int(idx_str)
						append(&light_indices, idx)
					}
					button.light_indices = light_indices[:]
					button.id = len(buttons)
					append(&buttons, button)
				}

				specs.buttons = buttons[:]
			}

			// max_buttons = max(max_buttons, len(specs.buttons))

			{
				start := strings.index(line, "{")
				end   := strings.last_index(line, "}")
				jolts_str := line[start+1:end]

				specs.wanted_joltages = make([]int, strings.count(jolts_str, ",")+1)
				i := 0
				for digit_str in strings.split_iterator(&jolts_str, ",") {
					digit, _ := strconv.parse_int(digit_str)
					specs.wanted_joltages[i] = digit
					i += 1
				}
			}

			append(&machines, specs)
		}

		print_config :: proc(config: []bool) {
			for val in config {
				fmt.print(val ? "#" : ".")
			}
			fmt.println()
		}

		// 13
		// fmt.println("max num buttons ever: ", max_buttons)

		part_1 :: false
		fewest_required := 0

		try_button_presses :: proc(machine: Machine, bit_mask: uint, config: []bool, target: []bool) -> (int, bool) {
			slice.zero(config)

			buttons_pressed := 0
			for b, i in machine.buttons {
				if bit_mask & (1 << uint(i)) != 0 {
					// fmt.print(i, " ")
					buttons_pressed += 1
					for idx in b.light_indices {
						config[idx] = !config[idx]
					}
				}
			}

			ok := slice.equal(config, target)
			return buttons_pressed, ok
		}

		get_num_combinations :: proc(count: int) -> uint {
			num_combinations: uint = 0
			for i in uint(0)..<uint(count) {
				num_combinations |= (1 << i)
			}
			return num_combinations
		}

		get_min_num_presses_for_configuration :: proc(
			machine: Machine,
			scratch_space: []bool,
			target_configuration: []bool,
		) -> (
			min_buttons_pressed: int,
			bitmask: uint,
			found: bool,
		) {
			min_buttons_pressed = len(machine.buttons) + 10

			// we can only do this bitmask thing because only ever 13 buttons or less on a machine. 
			num_combinations := get_num_combinations(len(machine.buttons))

			// print_config(machine.wanted_indicator_lights)
			// fmt.println("Got:")
			for bit_mask in 0..= num_combinations {
				// fmt.println();
				// print_config(scratch_space)
				buttons_pressed, ok := try_button_presses(machine, bit_mask, scratch_space, target_configuration)
				if !ok {continue}

				if buttons_pressed < min_buttons_pressed  {
					min_buttons_pressed = buttons_pressed
					bitmask = bit_mask
					found = true
				}
			}

			return
		}

		if part_1 {
			// just try every combination of buttons. In theory, you dont want to press any button twice, because that
			// is just the same as not having pressed that button. '//pressing button twice is dumb' as they say
			for machine, i in machines {
				on_configuration := make([]bool, len(machine.wanted_indicator_lights))
				defer delete(on_configuration)

				min_buttons_pressed, _, found := get_min_num_presses_for_configuration(
					machine,
					on_configuration,
					machine.wanted_indicator_lights
				)
				if !found {
					fmt.println(i, ":", machine)
					assert(false)
				}


				// fmt.println(min_buttons_pressed)
				fewest_required += min_buttons_pressed
			}
		} else {
			// I'm now doing what was described in https://www.reddit.com/r/adventofcode/comments/1pk87hl/2025_day_10_part_2_bifurcate_your_way_to_victory/
			// 1: use 'parity' to determine what buttons need to be pressed to achieve the same odd/evenness.
			//      Basically, if a joltage was odd, it means a button was pressed an odd number of times there, +/- some number of even presses.
			//		The solution can then be expressed as [buttons to make joltages even] + 2 * (some other buttons). This is a reccurance relationship,
			//      and is quite easy to write actually I think.
			// 
			//		Actually it is not easy as I thought. If more recursion is not possible, we need to backtrack and try another set of buttons
			//      that will result in an even number of buttons. Damn.
			for machine, i in machines {
				get_min_num_presses_for_joltage :: proc(
					machine: Machine,
				) -> (
					min_buttons_pressed_total: int,
					found_overall: bool,
				) {
					// power of 2 for good luck. (we only need 13 really)
					cache := make(map[[16]int]int)
					defer delete(cache)

					get_key :: proc(joltages: []int) -> (result: [16]int) {
						assert(len(joltages) <= 16)

						for val, i in joltages {
							result[i] = val
						}

						return
					}

					// -1 means not found.
					recursive :: proc(machine: Machine, wanted_joltage: []int, cache: ^map[[16]int]int) -> int {
						key := get_key(wanted_joltage)
						if res, ok := cache[key]; ok {return res}

						indicator_scratch_space := make([]bool, len(wanted_joltage))
						target_scratch_space    := make([]bool, len(wanted_joltage))
						defer delete(indicator_scratch_space)
						defer delete(target_scratch_space)
						
						for w_j, i in wanted_joltage {
							target_scratch_space[i] = w_j % 2 == 1
						}

						// we can only do this bitmask thing because only ever 13 buttons or less on a machine. 
						num_combinations := get_num_combinations(len(machine.buttons))

						min_buttons_pressed := -1

						// print_config(machine.wanted_indicator_lights)
						// fmt.println("Got:")
						for bit_mask in 0..= num_combinations {
							// fmt.println();
							// print_config(scratch_space)
							buttons_pressed, ok := try_button_presses(machine, bit_mask, indicator_scratch_space, target_scratch_space)
							if !ok {continue}

							wanted_joltage_over_2 := make([]int, len(wanted_joltage))
							defer delete(wanted_joltage_over_2)

							for val, i in wanted_joltage {
								wanted_joltage_over_2[i] = val
							}
							for b, i in machine.buttons {
								if bit_mask & (1 << uint(i)) != 0 {
									for idx in b.light_indices {
										wanted_joltage_over_2[idx] -= 1
									}
								}
							}

							was_negative := false
							for val, i in wanted_joltage {
								if val < 0 {
									was_negative = true
									break;
								}
							}
							if was_negative {continue}

							for val, i in wanted_joltage_over_2 {
								assert(val % 2 == 0)
								wanted_joltage_over_2[i] /= 2
							}

							is_zero := true
							for val in wanted_joltage_over_2 {
								if val != 0 {
									is_zero = false
									break
								}
							}
							val: int
							if is_zero {
								val = buttons_pressed
								// fmt.println(val, "zero|", wanted_joltage)
							} else {
								recursive_result := recursive(machine, wanted_joltage_over_2, cache)
								if recursive_result == -1 {continue}

								val = buttons_pressed + 2 * recursive_result
								// fmt.println(val, "not|", wanted_joltage)
							}

							if val != -1 {
								if min_buttons_pressed == -1 || val < min_buttons_pressed {
									min_buttons_pressed = val
								}
							}
						}

						cache[key]=min_buttons_pressed
						return min_buttons_pressed
					}

					result := recursive(machine, machine.wanted_joltages, &cache)
					return result, result != -1
				}
				min_buttons_pressed, found := get_min_num_presses_for_joltage(machine);
				assert(found)

				fewest_required += min_buttons_pressed
			}
		}

		// Part 1: 432. We couldnt find i=64, because we used len(wanted_indicator_lights) instead of len(buttons), rookie mistake. I am just doing a `continue` on the not-found case, maybe that will just work ?? No it didnt, of course.
		// Part 1 (Try 2): 436
		fmt.println("fewest required: ", fewest_required)
	}

	if .Day11 in days {
		fmt.println("--- DAY 11 ---")

		example := strings.trim_space(`
aaa: you hhh
you: bbb ccc
bbb: ddd eee
ccc: ddd eee fff
ddd: ggg
eee: out
fff: out
ggg: out
hhh: ccc fff iii
iii: out
`)

	example2 := strings.trim_space(`
svr: aaa bbb
aaa: fft
fft: ccc
bbb: tty
tty: ccc
ccc: ddd eee
ddd: hub
hub: fff
eee: dac
dac: fff
fff: ggg hhh
ggg: out
hhh: out
`)

	testcase := strings.trim_space(`
svr: aaa bbb
aaa: bbb 
bbb: ccc
ccc: dac
dac: fft
fft: out
`)

		text := read_file("./day11.txt")
		start_label := "svr"//"you"

		Device :: struct {
			id: string,
			out_connections:  [dynamic]^Device,
			in_connections: [dynamic]^Device,
		}

		devices := make(map[string]^Device)
		get_or_create_device :: proc(devices: ^map[string]^Device, id: string) -> ^Device {
			id := strings.trim_space(id)
			device, ok := devices[id]
			if !ok {
				device = map_insert(devices, id, new_clone(Device{ id=id }))^
			}
			return device
		}

		iter := text
		for line in strings.split_lines_iterator(&iter) {
			line := line
			label, _ := strings.split_iterator(&line, ":")
			line = strings.trim_left_space(line)

			in_device := get_or_create_device(&devices, label)

			for out in strings.split_iterator(&line, " ") {
				out_device := get_or_create_device(&devices, out)
				append(&in_device.out_connections, out_device)
				append(&out_device.in_connections, in_device)
			}
		}

		print_connections :: proc(device: ^Device) {
			for c in device.out_connections {
				fmt.print(c.id)
				fmt.print(" ")
			}
			fmt.println()
		}

		Edge :: struct { from: ^Device, to: ^Device }

		count_connections :: proc(devices: ^map[string]^Device, from, to: ^Device) -> int {
			cache := make(map[^Device]int)
			defer delete(cache)

			dfs :: proc(
				devices:  ^map[string]^Device,
				cache:    ^map[^Device]int,
				from, to:    ^Device,
			) -> int {
				if from == to {return 1}
				if from in cache {return cache[from]} // Massive performance speedup.

				total := 0
				for out in from.out_connections {
					total += dfs(devices, cache, out, to)
				}
				
				cache[from] = total

				return total
			}

			return dfs(devices, &cache, from, to)
		}

		part_1 :: false
		when part_1 {
			you, ok := devices["you"]; assert(ok)
			out, ok2 := devices["out"]; assert(ok2)

			total_paths_to_end := count_connections(&devices, you, out)

			// Part 1: 764
			//		btw. Part 1 with "svr" as the start - total paths: 228022847504134 so we probably cant just list out the paths and filter them ...
			fmt.println("total paths:", total_paths_to_end)
		} else {
			svr, has_svr := devices["svr"]; assert(has_svr)
			dac, has_dac := devices["dac"]; assert(has_dac)
			fft, has_fft := devices["fft"]; assert(has_fft)
			out, has_out := devices["out"]; assert(has_out)

			svr_to_dac := count_connections(&devices, svr, dac)
			dac_to_fft := count_connections(&devices, dac, fft)
			fft_to_out := count_connections(&devices, fft, out)

			svr_to_fft := count_connections(&devices, svr, fft)
			fft_to_dac := count_connections(&devices, fft, dac)
			dac_to_out := count_connections(&devices, dac, out)

			total_paths_to_end := 
				svr_to_dac * dac_to_fft * fft_to_out +
				svr_to_fft * fft_to_dac * dac_to_out

			// Part 2: 2744196265530. seems too high? // That's not the right answer; your answer is too low. xdk
			// Part 2: 3222261292860163020. ok this one was too high. 
			// Part 2: 2744196265531      nahhh
			// Part 2: 
			//		btw. Part 1 with "svr" as the start - total paths: 228022847504134 so we probably cant just list out the paths and filter them ...
			// Part 2: I figured it out. Our algorithm works for part 1, but it was actually wrong.
			//		   It used a dijkstra-like bfs approach, which is correct for finding the shortest path, but it isn't correct to find the total number of paths.
			//		   For example, a graph like  { a -> [b, c], b -> c, c -> out } - the second traversal kicked off from 'a' will reach 'c' too late to contribute
			//		   to the total path count, so we will be missing a bunch of paths. The correct approach is something like a topological sort that reaches all a nodes inward connections before processing it somehow.
			//         Using this approach, I ended up with something that looks a lot like the other screenshots on the odin AOC discord channel, which I previously did not understand at the time that I peeked at them.
			// New answer: 
			fmt.println("total paths:", total_paths_to_end)
		}
	}

	if .Day12 in days {
		fmt.println("--- DAY 12 ---")

		example := strings.trim_space(`
0:
###
##.
##.

1:
###
##.
.##

2:
.##
###
##.

3:
##.
###
##.

4:
###
#..
###

5:
###
.#.
###

4x4: 0 0 0 0 2 0
12x5: 1 0 1 0 2 2
12x5: 1 0 1 0 3 2
`)

		text := read_file("./day12.txt")

		Shape :: struct {
			width, height: int,
			shape: []bool,
		}

		blocks := strings.split(text, "\n\n")
		if len(blocks) == 1 {
			blocks = strings.split(text, "\r\n\r\n")
		}

		shapes := make([]Shape, len(blocks)-1)
		fmt.println(len(blocks))

		for block, i in blocks[0:len(blocks)-1] {
			lines  := strings.split_lines(block)[1:]
			width  := len(lines[0])
			height := len(lines)
			shape  := make([]bool, width * height)

			for line, line_idx in lines {
				for char, col_idx in line {
					idx := line_idx * width + col_idx
					shape[idx] = char == '#'
				}
			}

			shapes[i] = Shape{
				width  = width,
				height = height,
				shape  = shape
			}
			fmt.println(i, width, height)
		}

		iter := blocks[len(blocks) - 1]
		can_fit := 0
		for areas_str in strings.split_lines_iterator(&iter) {
			areas_str := areas_str
			dim_part, _ := strings.split_iterator(&areas_str, " ")
			quantities_part := areas_str

			w_str, _ := strings.split_iterator(&dim_part, "x")
			h_str, _ := strings.split_iterator(&dim_part, "x")

			w, _ := strconv.parse_int(w_str)
			h, _ := strconv.parse_int(h_str)

			area := w * h
			min_area_required := 0
			shape_id := 0
			for quantity_str in strings.split_iterator(&quantities_part, " ") {
				defer shape_id += 1
				quantity, _ := strconv.parse_int(quantity_str)
				shape := shapes[shape_id]
				min_area_required += (shape.width * shape.height) * quantity
			}

			if min_area_required <= area {
				can_fit += 1
				continue
			}

			// TODO: check if we can do some tetris magic to fit the presents in the smaller area.
		}

		// You don't have enough stars to finish decorating the North Pole, though. You need 1 more.
		// Part 1: 481. It worked. turns out we didnt need to do the tetris magic, yet.
		fmt.println("can_fit", can_fit)
	}
}
