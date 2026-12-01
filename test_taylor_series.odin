package main
import "core:fmt"
import "core:log"
import "core:testing"

@(test)
simple_polynomial_test :: proc(t: ^testing.T) {
	// determine the taylor series of x**2 about x0 = 2
	x0: f64 = 2.0
	ts: TaylorSeries
	ts.x0 = x0
	//initialize coefficients to the TaylorSeries of x = h + 2 = 2 + 1*x:
	ts.ci = 0
	ts.ci[0] = x0
	ts.ci[1] = 1
	x2_ts := polynomial_ts(&ts, alpha = 2)
	log.infof("x² coefficients: %v", x2_ts.ci)
	// expected result:
	// x**2 = (2+h)**2 = 4 +4*h+h**2 => ci={4,4,1,...}
	e_ci: [3]f64 = {4, 4, 1}
	for want, i in e_ci {
		testing.expect(t, x2_ts.ci[i] == want)
	}
	testing.expect_value(t, evaluate_ts(&x2_ts, 2.0), f64(4))
	testing.expect_value(t, evaluate_ts(&x2_ts, 2.5), f64(2.5 * 2.5))

}

@(test)
polynomial_ts_equals_mul_ts :: proc(t: ^testing.T) {
	x0: f64 = 3.0
	x_ts := TaylorSeries {
		x0 = x0,
	}
	// h = x-x0, f(x) = x = x0+h
	x_ts.ci[0], x_ts.ci[1] = x0, 1
	p_ts := polynomial_ts(&x_ts, alpha = 3)
	x2_ts := mul_ts(&x_ts, &x_ts)
	mul_ts := mul_ts(&x_ts, &x2_ts)

	testing.expect(t,mul_ts == p_ts)
}
