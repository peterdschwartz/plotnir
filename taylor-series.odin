package main
import "core:math"

MAX_ORDER :: 8

Coefficients :: distinct [MAX_ORDER + 1]f64

TaylorSeries :: struct {
	x0: f64,
	ci: Coefficients,
}

/*
Evaluate TS using Horner's Method:
	P(x) = ((a_n*x + a_{n-1})*x+a_{n-2})*x...+a_1)*x +a_0

	for a cubic case:
		P(x) = ((a_3*x+a_2)*x +a_1)*x + a_0
				= a_3*x^3 + a_2*x^2 + a_1*x + a_0
*/
evaluate_ts :: proc(ts: ^TaylorSeries, x: f64) -> f64 {
	h: f64 = x - ts.x0
	res: f64 = ts.ci[MAX_ORDER]
	for i := MAX_ORDER - 1; i >= 0; i -= 1 {
		res = res * h + ts.ci[i]
	}
	return res
}

/* Calculates the Taylor Series of a function p(f(t)) = f(t)^a
	using the recursion relation:
	|   p_k = (1/(k*f_0)) SUM{j=0..k-1}(a*(k-j)-j)*f_{k-j}*p_j
*/
polynomial_ts :: proc(ts: ^TaylorSeries, alpha: f64) -> (p_ts: TaylorSeries) {

	ensure(ts.ci[0] != 0)
	//Update c0
	p_ts.x0 = ts.x0
	p_ts.ci[0] = math.pow_f64(ts.ci[0], alpha)

	for k in 1 ..= MAX_ORDER {
		sum: f64 = 0.0
		for j in 0 ..< k {
			sum += (alpha * f64(k - j) - f64(j)) * ts.ci[k - j] * p_ts.ci[j]
		}
		sum *= (1.0 / (f64(k) * ts.ci[0]))
		p_ts.ci[k] = sum
	}
	return p_ts
}

/*
	The recursion relation for the taylor series of a function: p(x) = f(x)*g(x)
		p_k = SUM{j=0..k}(f_j*g_{k-j})
*/
mul_ts :: proc(f: ^TaylorSeries, g: ^TaylorSeries) -> (p: TaylorSeries) {
	p.x0 = g.x0

	for k in 0 ..= MAX_ORDER {
		sum: f64 = 0.0
		for j in 0 ..= k {
			sum += f.ci[j] * g.ci[k - j]
		}
		p.ci[k] = sum
	}

	return p
}

/*
	The recursion relation for Taylor series of a p(x) = f(x)/g(x)
		p_k = (1/g0)*[f_k - SUM{j=0,k-1} p_j*g_{k-j}]
*/
div_ts :: proc(f: ^TaylorSeries, g: ^TaylorSeries) -> (p: TaylorSeries) {
	ensure(g.ci[0] != 0)
	p.x0 = g.x0

	for k in 0 ..= MAX_ORDER {
		sum: f64 = f.ci[k] / g.ci[0]
		for j in 0 ..= k - 1 {
			sum += p.ci[j] * g.ci[k - j]
		}
		p.ci[k] = sum
	}
	return p
}

add_ts :: proc(f: ^TaylorSeries, g: ^TaylorSeries, alpha: f64) -> (p: TaylorSeries) {
	p.x0 = g.x0
	p.ci = f.ci + alpha * g.ci
	return p
}

/*
 The recursion relation for Taylor series of p(x) = exp(f(x))
	p_k = (1/k) SUM{i=0,k-1}(k-i)*f_{k-i}*e_i
*/
exp_ts :: proc(f: ^TaylorSeries) -> (e: TaylorSeries) {
	e.x0 = f.x0
	e.ci[0] = math.exp_f64(f.ci[0])
	for k in 1 ..= MAX_ORDER {
		sum: f64 = 0.0
		for i in 0 ..< k {
			sum += f64(k - i) * f.ci[k - i] * e.ci[i]
		}
		e.ci[k] = sum / f64(k)
	}
	return e
}

/*
	The recursion relations for sine and cosine are related:
		
*/
