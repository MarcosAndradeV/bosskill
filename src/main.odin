package game

import "core:fmt"
import la "core:math/linalg"
import "core:os"
import rl "vendor:raylib"

title :: "Bosskill"
screen_width :: 1280
screen_height :: 720
FPS :: 60


GRAVITY :: 800.0
MAX_FALL_SPEED :: 800.0
JUMP_SPEED :: 500.0
MOVE_SPEED :: 200.0
ACCELERATION :: 1200.0
FRICTION :: 800.0
PLAYER_SIZE :: 32.0
COYOTE_TIME_MAX :: 0.1

Player :: struct {
    pos:         rl.Vector2,
    vel:         rl.Vector2,
    on_ground:   bool,
    was_grounded: bool,
    size:        f32,
    coyote_time: f32,
}

Platform :: struct {
    rect:  rl.Rectangle,
    color: rl.Color,
}

move_towards :: proc(current, target, max_delta: f32) -> f32 {
    if abs(target - current) <= max_delta {
        return target
    }
    return current + (1 if target > current else -1) * max_delta
}

main :: proc() {
    rl.InitWindow(screen_width, screen_height, title)
    defer rl.CloseWindow()
    rl.SetTargetFPS(FPS)

    player := Player {
        pos         = {100, 500},
        size        = PLAYER_SIZE,
    }

    platforms := []Platform {
        {{0, screen_height - 50, screen_width, 50}, rl.BROWN},
        {{200, 600, 150, 20}, rl.DARKGRAY},
        {{450, 500, 150, 20}, rl.DARKGRAY},
        {{700, 400, 150, 20}, rl.DARKGRAY},
        {{950, 300, 150, 20}, rl.DARKGRAY},
        {{300, 350, 200, 20}, rl.DARKGRAY},
        {{800, 200, 150, 20}, rl.DARKGRAY},
    }

    for !rl.WindowShouldClose() {
        dt := rl.GetFrameTime()

        player.was_grounded = player.on_ground

        horizontal_input: f32 = 0
        if rl.IsKeyDown(.LEFT) {
            horizontal_input += -1
        }
        if rl.IsKeyDown(.RIGHT) {
            horizontal_input += 1
        }

        if horizontal_input != 0 {
            target_vel_x := horizontal_input * MOVE_SPEED
            player.vel.x = move_towards(player.vel.x, target_vel_x, ACCELERATION * dt)
        } else {
            player.vel.x = move_towards(player.vel.x, 0, FRICTION * dt)
        }

        if (rl.IsKeyPressed(.UP)) {
            if player.on_ground || player.coyote_time > 0 {
                player.vel.y = -JUMP_SPEED
                player.on_ground = false
                player.coyote_time = 0
            }
        }

        if (rl.IsKeyReleased(.UP)) && player.vel.y < 0 {
            player.vel.y *= 0.5
        }

        if !player.on_ground {
            player.vel.y += GRAVITY * dt
            player.vel.y = MAX_FALL_SPEED if rl.IsKeyDown(.DOWN) else min(player.vel.y, MAX_FALL_SPEED)

            if player.coyote_time > 0 {
                player.coyote_time -= dt
            }
        }

        player.pos.x += player.vel.x * dt
        player.pos.y += player.vel.y * dt

        player_rect := rl.Rectangle{player.pos.x, player.pos.y, player.size, player.size}
        player.on_ground = false

        for &platform in platforms {
            if rl.CheckCollisionRecs(player_rect, platform.rect) {
                overlap_x := min(player_rect.x + player_rect.width - platform.rect.x,
                                platform.rect.x + platform.rect.width - player_rect.x)
                overlap_y := min(player_rect.y + player_rect.height - platform.rect.y,
                                platform.rect.y + platform.rect.height - player_rect.y)

                if abs(overlap_x) < abs(overlap_y) {
                    if player.vel.x > 0 && player.pos.x < platform.rect.x {
                        player.pos.x = platform.rect.x - player.size
                    } else if player.vel.x < 0 && player.pos.x > platform.rect.x {
                        player.pos.x = platform.rect.x + platform.rect.width
                    }
                    player.vel.x = 0
                } else {
                    if player.vel.y > 0 && player.pos.y < platform.rect.y {
                        player.pos.y = platform.rect.y - player.size
                        player.vel.y = 0
                        player.on_ground = true

                        if !player.was_grounded {
                            player.coyote_time = COYOTE_TIME_MAX
                        }
                    } else if player.vel.y < 0 && player.pos.y > platform.rect.y {
                        player.pos.y = platform.rect.y + platform.rect.height
                        player.vel.y = 0
                    }
                }
            }
        }

        if player.pos.x < 0 {
            player.pos.x = 0
        }
        if player.pos.x > screen_width - player.size {
            player.pos.x = screen_width - player.size
        }

        if player.pos.y > screen_height {
            player.pos = {100, 500}
            player.vel = {0, 0}
        }

        if player.was_grounded && !player.on_ground && player.vel.y >= 0 {
            player.coyote_time = COYOTE_TIME_MAX
        }

        rl.BeginDrawing()
        rl.ClearBackground(rl.SKYBLUE)

        // Draw platforms
        for platform in platforms {
            rl.DrawRectangleRec(platform.rect, platform.color)
            rl.DrawRectangle(
                i32(platform.rect.x),
                i32(platform.rect.y),
                i32(platform.rect.width),
                3,
                rl.LIGHTGRAY,
            )
        }

        player_color := rl.RED if player.vel.y >= 0 else rl.ORANGE
        rl.DrawRectangle(
            i32(player.pos.x),
            i32(player.pos.y),
            i32(player.size),
            i32(player.size),
            player_color,
        )

        rl.DrawCircle(i32(player.pos.x + 8), i32(player.pos.y + 10), 3, rl.WHITE)
        rl.DrawCircle(i32(player.pos.x + 24), i32(player.pos.y + 10), 3, rl.WHITE)
        rl.DrawCircle(i32(player.pos.x + 8), i32(player.pos.y + 10), 1, rl.BLACK)
        rl.DrawCircle(i32(player.pos.x + 24), i32(player.pos.y + 10), 1, rl.BLACK)

        rl.EndDrawing()
    }
}
