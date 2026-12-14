shader_type canvas_item;

group_uniforms Floating;
uniform float float_height : hint_range(0.0, 100.0) = 14.0;
uniform float float_speed : hint_range(0.0, 5.0) = 1.5;
uniform float float_phase : hint_range(0.0, 6.28) = 0.0;

void vertex() {
    float movement = sin(TIME * float_speed + float_phase);
    VERTEX.y -= movement * float_height;
}