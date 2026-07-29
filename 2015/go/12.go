///usr/bin/env go run $0 $@ ; exit
package main

import (
	"fmt"
	"regexp"
	"strconv"

	"github.com/zogwarg/advent-of-code/utils/go"
)

func main() {
	input := string(utils.GetInputBytes())

	// Only get tokens that matter
	r := regexp.MustCompile(`(-?\d+|[{}[\]]|"red")`)

	sum := 0
	level := []int{0}
	state := []bool{true}
	brace := []bool{true}

	for _, s := range r.FindAllString(input, -1) {
		// PUSH
		if s == "{" {
			state = append(state, state[len(state)-1])
			brace = append(brace, true)
			level = append(level, 0)
		} else if s == "[" {
			state = append(state, state[len(state)-1])
			brace = append(brace, false)
			level = append(level, 0)
		// POP
		} else if s == "}" || s == "]" {
			state = state[0 : len(state)-1]
			brace = brace[0 : len(brace)-1]
			level[len(level)-2] += level[len(level)-1]
			level = level[0 : len(level)-1]
		// RED in object scope
		} else if s == "\"red\"" && brace[len(brace)-1] {
			level[len(level)-1] = 0
			state[len(state)-1] = false
		// ADD numbers
		} else if state[len(state)-1] {
			i, _ := strconv.Atoi(s)
			sum += i
			if state[len(state)-1] {
				level[len(level)-1] += i
			}
		}
	}

	fmt.Printf("Part A: %d\n", sum)
	fmt.Printf("Part B: %d\n", level[0])
}
