package main
import fmt "core:fmt"
import math "core:math"
import mem "core:mem"
import strconv "core:strconv"
import rl "vendor:raylib"

main :: proc() {

	when ODIN_DEBUG {
		track: mem.Tracking_Allocator
		mem.tracking_allocator_init(&track, context.allocator)
		context.allocator = mem.tracking_allocator(&track)
		defer {
			if len(track.allocation_map) > 0 {
				fmt.eprintf("===== %v allocations not freed: ====\n", len(track.allocation_map))
				for _, entry in track.allocation_map {
					fmt.eprintf("- %v bytes @ %v\n", entry.size, entry.location)
				}
			}
			mem.tracking_allocator_destroy(&track)
		}
	}

	screen_width :: 1920
	screen_height :: 1080
	NPTS :: 100
	rl.SetConfigFlags({.MSAA_4X_HINT, .WINDOW_HIGHDPI})
	rl.InitWindow(screen_width, screen_height, "sine cosine example [odin]")
	defer rl.CloseWindow()

	fig: Figure
	init_figure(&fig)
	defer destroy_figure(&fig)


	domain := SampleSpace {
		x_min    = 0.,
		x_max    = 2.0 * math.PI,
		y_min    = -1,
		y_max    = 1,
		n_points = NPTS,
	}

	add_plot(
		&fig,
		title = "Trig",
		domain = domain,
		curves = {
			FunctionSpec{label = "sine", fn = math.sin_f32},
			FunctionSpec{label = "cosine", fn = math.cos_f32},
		},
	)


	exp_domain := SampleSpace {
		x_min    = -1.0,
		x_max    = 3.0,
		y_min    = 0,
		y_max    = 20,
		n_points = NPTS,
	}
	add_plot(
		&fig,
		title = "Exp",
		domain = exp_domain,
		curves = {FunctionSpec{label = "exp", fn = math.exp_f32}},
	)


	// After InitWindow, while the window is still open.
	width, height := rl.GetScreenWidth(), rl.GetScreenHeight()
	cached := rl.LoadRenderTexture(width, height)
	defer rl.UnloadRenderTexture(cached)

	// Render the figure once.
	rl.BeginTextureMode(cached)
	rl.ClearBackground(rl.RAYWHITE)
	draw_figure(&fig)
	rl.EndTextureMode()

	// Present the cached figure and process events every frame.
	source := rl.Rectangle{0, 0, f32(width), -f32(height)}
	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.RAYWHITE)
		rl.DrawTextureRec(cached.texture, source, rl.Vector2{0, 0}, rl.WHITE)
		rl.DrawFPS(10, 10)
		rl.EndDrawing()
	}


}
