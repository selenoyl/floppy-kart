class_name JoinCode
## Turns the host's address into a short code to read out, and back again.
## Only the address is in the code, so it works on one PC or a home network.
## Steam lobby codes will replace this for playing over the internet.

## No I, L, O or U, which are easy to mix up.
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LENGTH := 7


static func from_address(address: String) -> String:
	var number := 0
	for part in address.split("."):
		number = number * 256 + int(part)
	number = number * 8 + _check_digit(number)
	var code := ""
	for i in LENGTH:
		code = LETTERS[number % 32] + code
		number /= 32
	return code.insert(4, "-")


## The address in a code, or "" if it was mistyped.
static func to_address(code: String) -> String:
	var tidy := code.to_upper().replace("O", "0").replace("I", "1").replace("L", "1")
	tidy = tidy.replace("-", "").replace(" ", "")
	if tidy.length() != LENGTH:
		return ""
	var number := 0
	for letter in tidy:
		var value := LETTERS.find(letter)
		if value < 0:
			return ""
		number = number * 32 + value
	var address := number >> 3
	if _check_digit(address) != number % 8:
		return ""
	return "%d.%d.%d.%d" % [address >> 24, (address >> 16) & 255, (address >> 8) & 255, address & 255]


## Catches most typing mistakes.
static func _check_digit(number: int) -> int:
	var sum := 5
	while number > 0:
		sum = (sum * 3 + number % 32) % 61
		number /= 32
	return sum % 8
