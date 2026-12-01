package main
import "base:runtime"
import fmt "core:fmt"
import vmem "core:mem/virtual"
import "core:slice"
import rl "vendor:raylib"

AxesLocation :: enum {
	Origin, // axes are drawn at origin
	Bounds, // axes are drawn using domain mid point
}

EndPoints :: struct {
	start, end: rl.Vector2,
}

PlotError :: enum {
	None,
	OriginOutsideDomain,
}

Figure :: struct {
	plots: [dynamic]Plot,
	arena: vmem.Arena,
}

Plot :: struct {
	domain:  SampleSpace,
	curves:  map[string]FunctionSpec,
	values:  map[string]#soa[dynamic]Point,
	title:   string,
	x_label: string,
	y_label: string,
}

init_figure :: proc(fig: ^Figure) {
	arena_err := vmem.arena_init_growing(&fig.arena)
	ensure(arena_err == nil)
	arena_alloc := vmem.arena_allocator(&fig.arena)
	fig.plots = make([dynamic]Plot, arena_alloc)
}

destroy_figure :: proc(fig: ^Figure) {
	vmem.arena_destroy(&fig.arena)
	fig^ = {}
}

add_plot :: proc(
	fig: ^Figure,
	title: string,
	domain: SampleSpace,
	curves: []FunctionSpec,
) -> bool {
	c := context
	context.allocator = vmem.arena_allocator(&fig.arena)
	n_plots := len(fig.plots)
	append(&fig.plots, Plot{title = title, domain = domain})

	for curve in curves {
		add_curve(&fig.plots[n_plots], curve)
	}

	return true
}

// add_curves_to_plot :: proc(fig: ^Figure, plot_title: string, curves: []FunctionSpec) {
// 	c := context
// 	context.allocator = vmem.arena_allocator(&fig.arena)
//
// 	index := 0
// 	for p, i in fig.plots {
// 		if p.title == plot_title {
// 			index = i
// 			break
// 		}
// 	}
// 	for curve in curves {
// 		add_curve(&fig.plots[index], curve)
// 	}
// }


add_curve :: proc(plot: ^Plot, curve: FunctionSpec) {
	if len(plot.curves) == 4 do panic("A Plot can only have at most 4 curves!!")
	plot.curves[curve.label] = curve
	//Evaluate Fn:
	plot.values[curve.label] = create_fn_points(plot.domain, curve.fn)
}

draw_figure :: proc(fig: ^Figure) {
	c := context
	c.allocator = vmem.arena_allocator(&fig.arena)
	n_plots := len(fig.plots)

	placements := make([dynamic]PlotPlacement, 0, n_plots)
	switch n_plots {
	case 1:
		// assign_at(&placements, 0, .Center)
		append(&placements, .Center)
	case 2:
		append(&placements, .TopHalf, .BottomHalf)
	case 3:
		append(&placements, .UpLeftQuad, .UpRightQuad, .DownLeftQuad)
	case 4:
		append(&placements, .UpLeftQuad, .UpRightQuad, .DownLeftQuad, .DownRightQuad)
	}


	border: i32 = 60

	for &plot, index in fig.plots {
		slot := plot_slot(placements[index], rl.GetScreenWidth(), rl.GetScreenHeight(), border)
		draw_plot(&plot, slot)
	}

}

draw_plot :: proc(plot: ^Plot, slot: rl.Rectangle) {

	colors := [?]rl.Color{rl.BLUE, rl.RED, rl.YELLOW, rl.BLACK}
	draw_axes(plot.domain, slot, .Origin)

	// pixels_map := make(map[string][]rl.Vector2, len(plot.curves))

	c_idx := 0
	for fname, values in plot.values {
		pixels := transform_data_to_pixels(plot.domain, values[:], slot)
		rl.DrawSplineLinear(raw_data(pixels), plot.domain.n_points, 2.0, colors[c_idx])
		c_idx += 1
	}

}


draw_axes :: proc {
	draw_axes_by_loc,
}


get_origin :: proc(
	domain: SampleSpace,
	rect: rl.Rectangle,
) -> (
	pts: [2]EndPoints,
	err: PlotError,
) {
	if domain.x_min > 0 || domain.x_max < 0 {
		return pts, .OriginOutsideDomain
	}
	origin: rl.Vector2

	origin.x = rect.x - f32(rect.width) * domain.x_min / (domain.x_max - domain.x_min)
	origin.y = rect.y + rect.height * domain.y_max / (domain.y_max - domain.y_min)

	pts.x = {
		start = {rect.x, origin.y},
		end   = {rect.x + rect.width, origin.y},
	}

	y_start := origin.y if domain.y_min >= 0 else rect.y + rect.height
	pts.y = {
		start = {origin.x, y_start},
		end   = {origin.x, rect.y},
	}

	return pts, .None
}

draw_axes_by_loc :: proc(domain: SampleSpace, rec: rl.Rectangle, loc: AxesLocation) -> PlotError {

	// Wave graph axes
	color :: rl.GRAY
	line_thickness: f32 = 3.0
	font_size: i32 = 20
	tick_space: i32 = 14

	x_axis_pts, y_axis_pts: EndPoints
	switch loc {
	case .Origin:
		axes_pts := get_origin(domain, rec) or_return
		x_axis_pts = axes_pts.x
		y_axis_pts = axes_pts.y
	case .Bounds:
		x_axis_pts = {{rec.x, rec.y + rec.height / 2}, {rec.x + rec.width, rec.y + rec.height / 2}}
		y_axis_pts = {{rec.x, rec.y}, {rec.x, rec.y + rec.height}}
	}

	//y-axis
	rl.DrawLineEx(y_axis_pts.start, y_axis_pts.end, line_thickness, color)
	// x - axis
	rl.DrawLineEx(x_axis_pts.start, x_axis_pts.end, line_thickness, color)

	// Wave graph axis labels
	start_x := i32(rec.x)
	start_y := i32(rec.y)
	width := i32(rec.width)
	height := i32(rec.height)

	//y_max
	tick := fmt.ctprintf("%.2f", domain.y_max)
	add_tick(
		pos_x = start_x,
		pos_y = start_y - tick_space,
		font_size = font_size,
		label = domain.y_max,
		color = color,
	)
	add_tick(
		pos_x = start_x - tick_space,
		pos_y = start_y + height,
		font_size = font_size,
		label = domain.y_min,
		color = color,
	)

	add_tick(
		pos_x = start_x + width + tick_space,
		pos_y = i32(x_axis_pts.end.y),
		font_size = font_size,
		label = domain.x_max,
		color = color,
	)

	return .None
}

add_tick :: proc(pos_x, pos_y, font_size: i32, label: any, color: rl.Color) {

	info := type_info_of(label.id)
	text: cstring
	switch label.id {
	case typeid_of(f32), typeid_of(f64):
		text = fmt.ctprintf("%.2f", label)
	case:
		text = fmt.ctprintf("%v", label)
	}

	label_width := rl.MeasureText(text, font_size)
	rl.DrawText(text, pos_x - label_width / 2, pos_y, font_size, color)
}


PlotPlacement :: enum {
	Center,
	LeftHalf,
	RightHalf,
	TopHalf,
	BottomHalf,
	UpLeftQuad,
	UpRightQuad,
	DownLeftQuad,
	DownRightQuad,
}

plot_slot :: proc(
	placement: PlotPlacement,
	screen_width, screen_height: i32,
	border: i32,
) -> rl.Rectangle {

	b := f32(border)
	w, h := f32(screen_width), f32(screen_height)
	half_w, half_h := w * 0.5, h * 0.5

	rect: rl.Rectangle
	switch placement {
	case .Center:
		rect = {0, 0, w, h}
	case .LeftHalf:
		rect = {0, 0, half_w, h}
	case .RightHalf:
		rect = {half_w, 0, half_w, h}
	case .TopHalf:
		rect = {0, 0, w, half_h}
	case .BottomHalf:
		rect = {0, half_h, w, half_h}
	case .UpLeftQuad:
		rect = {0, 0, half_w, half_h}
	case .UpRightQuad:
		rect = {half_w, 0, half_w, half_h}
	case .DownLeftQuad:
		rect = {0, half_h, half_w, half_h}
	case .DownRightQuad:
		rect = {half_w, half_h, half_w, half_h}
	}
	rect.x += b
	rect.y += b
	rect.width -= 2 * b
	rect.height -= 2 * b
	return rect
}
