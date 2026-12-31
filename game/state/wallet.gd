class_name Wallet extends RefCounted
## Saldo y dos políticas de cobro. La clínica acepta pagos parciales, las compras no.
const STARTING_MONEY := 3000
var balance := STARTING_MONEY


func earn(amount: int) -> void:
	balance += maxi(0, amount)


func pay(amount: int) -> int:
	var paid := clampi(amount, 0, balance)
	balance -= paid
	return paid


func try_pay(price: int) -> bool:
	if price < 0 or balance < price:
		return false
	balance -= price
	return true
