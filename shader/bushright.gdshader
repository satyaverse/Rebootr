shader_type canvas_item;

global uniform vec2 player_pos;

uniform float push_radius = 40.0;
uniform float spread_amount = 0.05;
uniform float left_edge = -32.0; // tepi kiri gambar relatif terhadap origin

void vertex() {
    vec2 plant_pos = MODEL_MATRIX[3].xy;

    float dist = distance(plant_pos, player_pos);
    float influence = 0.0;
    if (dist < push_radius) {
        influence = 1.0 - dist / push_radius;
    }

    // Hanya X yang diskalakan, tepi kiri tidak bergerak
    VERTEX.x = left_edge + (VERTEX.x - left_edge) * (1.0 + spread_amount * influence);
}