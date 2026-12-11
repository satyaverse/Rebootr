shader_type canvas_item;

global uniform vec2 player_pos;

uniform float push_radius = 5.0;
uniform float spread_amount = 0.1;
uniform vec2 center = vec2(0.0); // titik tengah gambar relatif terhadap origin node

void vertex() {
    vec2 plant_pos = MODEL_MATRIX[3].xy;

    float dist = distance(plant_pos, player_pos);
    float influence = 0.0;
    if (dist < push_radius) {
        influence = 1.0 - dist / push_radius;
    }

    // Skala dari titik tengah, titik tengah itu sendiri tidak bergerak
    VERTEX = center + (VERTEX - center) * (1.0 + spread_amount * influence);
}