class_name SnakeAppleWallet
extends RefCounted
## Run-local currency. Lifetime collection and available balance are independent
## fields so a later shop can spend balance without losing the run statistics.
## Shop spending changes only the available balance, never the run statistics.

var total_collected: int = 0
var balance: int = 0


func collect_apple(value: int = 1) -> void:
	total_collected += 1
	balance += maxi(0, value)


func try_spend(amount: int) -> bool:
	if amount < 0 or amount > balance:
		return false
	balance -= amount
	return true


func reset() -> void:
	total_collected = 0
	balance = 0
