class_name SnakeAppleWallet
extends RefCounted
## Run-local currency. Lifetime collection and available balance are independent
## fields so a later shop can spend balance without losing the run statistics.
## Spending, purchases and persistence are deliberately not implemented yet.

var total_collected: int = 0
var balance: int = 0


func collect_apple() -> void:
	total_collected += 1
	balance += 1


func reset() -> void:
	total_collected = 0
	balance = 0
