package main

import (
	"fmt"
	"go/parser"
	"syscall/js"

	"github.com/traefik/yaegi/interp"
	"github.com/traefik/yaegi/stdlib"
)

func main() {
	session := interp.New(interp.Options{})
	if err := session.Use(stdlib.Symbols); err != nil {
		js.Global().Call("goKernelFailed", err.Error())
		return
	}

	execute := js.FuncOf(func(_ js.Value, args []js.Value) (result any) {
		defer func() {
			if failure := recover(); failure != nil {
				result = map[string]any{"error": fmt.Sprint(failure)}
			}
		}()

		code := args[0].String()
		value, err := session.Eval(code)
		if err != nil {
			return map[string]any{"error": err.Error()}
		}

		// Display the value of a standalone expression. Declarations and statements
		// can still write their output through the normal Go standard library.
		if _, err := parser.ParseExpr(code); err == nil && value.IsValid() && value.CanInterface() {
			return map[string]any{"value": fmt.Sprint(value.Interface())}
		}
		return map[string]any{}
	})
	defer execute.Release()
	js.Global().Call("goKernelReady", execute)
	select {}
}
