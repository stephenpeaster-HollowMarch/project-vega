// Where every picture of a pickup lies in the two sheets. The pickups are drawn
// with it, and overdrive and the black hole use it to leave out their exact shape.
const vec2 SIZE = vec2(2048.0, 1768.0);
const vec4 CAGES[5] = { vec4(8.0, 1264.0, 223.0, 496.0), vec4(247.0, 1237.0, 349.0, 523.0), vec4(612.0, 1487.0, 375.0, 273.0), vec4(1003.0, 1229.0, 405.0, 531.0), vec4(1424.0, 1526.0, 187.0, 234.0) };
const vec2 WHOLE = vec2(4096.0, 3840.0);
// First row, width of one picture, pictures in a row, and how far its round
// body reaches from the middle. Negative: it turns the other way.
const vec4 FILMS[6] = { vec4(0.0, 231.0, 17.0, 0.315), vec4(768.0, 278.0, 14.0, -0.361), vec4(1536.0, 223.0, 18.0, -0.370), vec4(2048.0, 232.0, 17.0, -0.329), vec4(2816.0, 127.0, 32.0, -0.325), vec4(3328.0, 192.0, 21.0, 0.353) };
const float SHOTS = 36.0;
const float TURNS_A_SECOND = 0.22;
const vec2 GEM = vec2(227.0, 300.0);
const float GEM_TURNS = 0.40; // half turns a second
