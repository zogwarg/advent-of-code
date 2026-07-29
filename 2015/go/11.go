///usr/bin/env go run $0 $@ ; exit
package main

import (
	"fmt"
	"strings"

	"github.com/zogwarg/advent-of-code/utils/go"
)

func nextChar(char byte) (next byte, carry int) {
	if char == 'z' {
		carry = 1
		next = 'a'
	} else if char == 'h' || char == 'p' || char == 'k' {
		next = char + 2
	} else {
		next = char + 1
	}
	return
}

func next(password []byte) {
	n := len(password)
	carry, index := 1, 1

	for carry == 1 {
		password[n-index], carry = nextChar(password[n-index])
		index += 1
	}
}

func nextValid(password []byte) {
	n := len(password)
	for {
		next(password)
		if password[n-5] == password[n-4] && password[n-3] == password[n-4]+1 && password[n-2] == password[n-3]+1 && password[n-1] == password[n-2] {
			break
		}
	}
}

func main() {
	password := []byte(strings.TrimSpace(string(utils.GetInputBytes())))
	n := len(password)
	mid := password[n-6]

	if n < 7 || mid == password[n-7]+1 {
		panic("Assumptions about password not met!")
	}

	nextValid(password)
	fmt.Printf("Part A: %s\n", []byte(password))
	nextValid(password)
	fmt.Printf("Part B: %s\n", []byte(password))
}
