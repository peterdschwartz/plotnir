package main

import math "core:math"
import slice "core:slice"
import rl "vendor:raylib"

Point :: struct {
	x, y: f32,
}

SampleSpace :: struct {
	x_min, x_max: f32,
	y_min, y_max: f32,
	n_points:     i32,
}

RealFn :: proc "contextless" (x: f32) -> f32

FunctionSpec :: struct {
	fn:     RealFn,
	label:  string,
}


set_y_bounds :: proc(domain: ^SampleSpace, points: #soa[]Point) {
	xs, ys := soa_unzip(points)
	domain.y_min = slice.min(ys)
	domain.y_max = slice.max(ys)
}

/*
create_fn_points 
	# Arguments:
	- domain : Domain
	- fn: proc(x:f32)->f32
	# Returns:
	- #soa[dynamic]Point: fn evaluated on the domain points
*/
create_fn_points :: proc(domain: SampleSpace, fn: RealFn) -> #soa[dynamic]Point {
	points := make(#soa[dynamic]Point, domain.n_points, domain.n_points)

	dx: f32 = (domain.x_max - domain.x_min) / f32(domain.n_points - 1)
	for i: i32 = 0; i < domain.n_points; i += 1 {
		xp: f32 = domain.x_min + f32(i) * dx
		points[i].x = xp
		points[i].y = fn(xp)
	}
	return points
}

/*
  For RayLib the top left corner is the origin (0,0) and y increases going DOWN
   so we have to multiply the functions by -1 to map f(x) to raylib pixels

   mental model: 
    1) translate the axes so that the top-left corner is the origin: (x_min,y_max) ->(0,0)
         so trans. vector is: r = <-x_min, -y_max>
    2) Reflect about the x-axis 
    3) Scale to new bounds using factors:  W/(x_max-x_min) 
    4) translate to start location of the plot (0,0) -> (start.x,start.y)

   S*R*T*<x,y> = S*R <x-x_min, y-y_max> = S<x-x_min,y_max-y> 
               = < W*(x-x_min)/(x_max-x_min), H*(y_max-y)/(y_max-y_min) >

   ----------------------------------------------------------------
  | So then moving to the new start location on the window:
  |   x = rect.x + rect.width*(x - x_min)/(x_max - x_min)
  |   y = rect.y + rect.height*(y_max - y)/(y_max - y_min)
   ----------------------------------------------------------------
*/
transform_data_to_pixels :: proc(
	domain: SampleSpace,
	data: #soa[]Point,
	rect: rl.Rectangle,
) -> []rl.Vector2 {
	pixels := make([]rl.Vector2, len(data))

	data_width: f32 = domain.x_max - domain.x_min
	data_height: f32 = domain.y_max - domain.y_min
	for i: int = 0; i < len(data); i += 1 {
		pixels[i].x = rect.x + f32(rect.width) * (data[i].x - domain.x_min) / data_width
		pixels[i].y = rect.y + rect.height * (domain.y_max - data[i].y) / data_height
	}
	return pixels
}
