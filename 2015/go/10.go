///usr/bin/env go run $0 $@ ; exit
package main

import (
	"fmt"
	"strings"

	"github.com/zogwarg/advent-of-code/utils/go"
)

type trans struct {
	buffer string
	c      byte
}

// Buffer State transitions
var buffer_trans = map[trans]string{
	trans{"", '1'}: "1", trans{"1", '1'}: "11", trans{"2", '1'}: "1", trans{"3", '1'}: "1", trans{"11", '1'}: "", trans{"22", '1'}: "1",
	trans{"", '2'}: "2", trans{"1", '2'}: "2", trans{"2", '2'}: "22", trans{"3", '2'}: "2", trans{"11", '2'}: "2", trans{"22", '2'}: "",
	trans{"", '3'}: "3", trans{"1", '3'}: "3", trans{"2", '3'}: "3", trans{"3", '3'}: "", trans{"11", '3'}: "3", trans{"22", '3'}: "3",
}

// Emit state transitions
var emit_trans = map[trans]string{
	trans{"", '1'}: "", trans{"1", '1'}: "", trans{"2", '1'}: "12", trans{"3", '1'}: "13", trans{"11", '1'}: "31", trans{"22", '1'}: "22",
	trans{"", '2'}: "", trans{"1", '2'}: "11", trans{"2", '2'}: "", trans{"3", '2'}: "13", trans{"11", '2'}: "21", trans{"22", '2'}: "32",
	trans{"", '3'}: "", trans{"1", '3'}: "11", trans{"2", '3'}: "12", trans{"3", '3'}: "23", trans{"11", '3'}: "21", trans{"22", '3'}: "22",
	trans{"", 'x'}: "", trans{"1", 'x'}: "11", trans{"2", 'x'}: "12", trans{"3", 'x'}: "13", trans{"11", 'x'}: "21", trans{"22", 'x'}: "22",
}

func next(input []byte) (output []byte) {
	output = []byte("")

	buffer, emit := "", ""

	for _, c := range input {
		buffer, emit = buffer_trans[trans{buffer, c}], emit_trans[trans{buffer, c}]
		output = append(output, []byte(emit)...)
	}

	output = append(output, []byte(emit_trans[trans{buffer, 'x'}])...)

	return
}

func main() {
	n := next([]byte(strings.TrimSpace(string(utils.GetInputBytes()))))

	for i := 0; i < 39; i++ {
		n = next(n)
	}

	fmt.Printf("Part A: %d\n", len(n))

	for i := 0; i < 10; i++ {
		n = next(n)
	}

	fmt.Printf("Part B: %d\n", len(n))
}
