// Structs for Ray and Val
struct Ray {
    vec3 o; // Origin
    vec3 d; // Direction
};

struct Val {
    float v; // Signed distance
    int c;   // Cost
};

// Noise function for deformation
float noise(vec3 p) {
    return fract(sin(dot(p, vec3(12.9898, 78.233, 45.543))) * 43758.5453);
}

// Compute point on ray
vec3 Point(Ray ray, float t) {
    return ray.o + t * ray.d;
}

// Deformation function - Light surface noise
vec3 DeformSurface(vec3 p) {
    float noiseFactor = 0.2 * noise(p * 5.0);  // Scale noise for visibility
    p += noiseFactor * normalize(p);           // Modify surface position
    return p;
}

// Rotation matrix around the Y-axis
mat3 Ry(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat3(
        c, 0.0, -s,
        0.0, 1.0, 0.0,
        s, 0.0, c
    );
}

// Rotation matrix around the X-axis
mat3 Rx(float angle) {
    float s = sin(angle);
    float c = cos(angle);
    return mat3(
        1.0, 0.0, 0.0,
        0.0, c, s,
        0.0, -s, c
    );
}

// Primitives ------------------------------------------------------------------------------

// Ellipsoid
Val Ellipsoid(vec3 p, vec3 c, vec3 r) {
    vec3 q = (p - c) / r; // Scale the point according to the ellipsoid radii
    return Val(length(q) - 1.0, 1);
}

// Plane (ground plane)
Val Plane(vec3 p, vec3 n, vec3 o) {
    return Val(dot((p - o), n), 1);
}
// Fractional Brownian Motion (fBm)
float fBm(vec3 p) {
    float total = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    for (int i = 0; i < 5; i++) {  // 5 octaves of noise
        total += amplitude * noise(p * frequency);
        frequency *= 2.0;
        amplitude *= 0.5;
    }
    return total;
}

// Turbulence deformation using fBm
vec3 TurbulentSurface(vec3 p) {
    float turbulenceFactor = 0.5 * fBm(p * 5.0);  // Apply fBm to the surface
    p += turbulenceFactor * normalize(p);         // Displace surface based on noise
    return p;
}

vec3 AddBumps(vec3 p) {
    // Use noise to generate random height for bumps or dents
    float bumpHeight = 0.5 * sin(p.x * 5.0 + noise(p * 2.0)) * noise(p * 3.0);
    p += bumpHeight * normalize(p);  // Adjust surface by bump height
    return p;
}

// Function to add waves to the surface
vec3 AddWaves(vec3 p) {
    float waveFrequency = 5.0;     // Frequency of the waves
    float waveAmplitude = 0.2;     // Amplitude of the waves
    float wave = sin(p.x * waveFrequency) * waveAmplitude;  // Apply sine waves based on x-coordinate
    p.y += wave;                   // Modify the y-coordinate to add wave effect
    return p;
}


// Object Definition with Deformation and Rotation
Val object(vec3 p, mat3 rotationMatrix) {
    vec3 ellipsoidCenter = vec3(0., 0., 0.);  // Define the center of the ellipsoid

    //Apply rotation around the ellipsoid's center
    p = (p - ellipsoidCenter);          // Translate to origin
    p = rotationMatrix * p;             // Apply rotation
    p = (p + ellipsoidCenter);          // Translate back to original position

    // Apply light surface noise deformation
    // p = DeformSurface(p);
    // p = TurbulentSurface(p);
    // p = AddBumps(p);
    p = AddWaves(p);
    // Return Ellipsoid at the center with deformation and rotation
    return Ellipsoid(p, ellipsoidCenter, vec3(5, 5, 5));
}

// -------------------------------------------------------------------------
// Ray marching parameters
const int Steps = 200;   // Number of steps
const float Epsilon = .01; // Marching epsilon

// Object normal
vec3 ObjectNormal(vec3 p, mat3 rotationMatrix) {
    const float eps = .001;
    vec3 n;
    Val val = object(p, rotationMatrix);
    float v = val.v;
    n.x = object(vec3(p.x + eps, p.y, p.z), rotationMatrix).v - v;
    n.y = object(vec3(p.x, p.y + eps, p.z), rotationMatrix).v - v;
    n.z = object(vec3(p.x, p.y, p.z + eps), rotationMatrix).v - v;
    return normalize(n);
}

// Trace ray using ray marching
bool SphereTrace(Ray ray, float e, out float t, out int s, out int c, mat3 rotationMatrix) {
    bool h = false;

    // Start at the origin
    t = 0.0;
    c = 0;

    for (int i = 0; i < Steps; i++) {
        s = i;
        vec3 p = Point(ray, t);
        Val val = object(p, rotationMatrix);
        float v = val.v;
        c += val.c;

        // Hit object
        if (v < 0.) {
            h = true;
            break;
        }

        // Move along ray
        t += max(Epsilon, v);

        // Escape if marched too far away
        if (t > e) {
            break;
        }
    }
    return h;
}

// Lighting and Shading ------------------------------------------------------------------
// Background color
vec3 background(Ray ray) {
    return mix(vec3(.45, .55, .99), vec3(.65, .69, .99), ray.d.z * .5 + .5);
}

// Shadowing
float Shadow(vec3 p, vec3 n, vec3 l, mat3 rotationMatrix) {
    float t;
    int s;
    int c;
    bool hit = SphereTrace(Ray(p + Epsilon * n, l), 100., t, s, c, rotationMatrix);
    if (!hit) {
        return 1.;
    }
    return 0.;
}

// Shading and lighting
vec3 Shade(vec3 p, vec3 n, Ray eye, mat3 rotationMatrix) {
    const vec3 lp = vec3(5., 10., 25.);  // Light position
    vec3 l = normalize(lp - p);          // Light direction

    // Ambient color
    vec3 ambient = .25 + .25 * background(Ray(p, n));

    // Shadow computation
    float shadow = Shadow(p, n, l, rotationMatrix);

    // Phong diffuse
    vec3 diffuse = .35 * clamp(dot(n, l), 0., 1.) * vec3(1., 1., 1.);

    // Specular
    vec3 r = reflect(eye.d, n);
    vec3 specular = .15 * pow(clamp(dot(r, l), 0., 1.), 35.) * vec3(1., 1., 1.);

    return ambient + shadow * (diffuse + specular);
}

// Main image rendering function
void mainImage(out vec4 color, in vec2 pxy) {
    vec2 pixel = (-iResolution.xy + 2. * pxy) / iResolution.y;

    // Map the mouse to rotation angles
    float angleX = (iMouse.y / iResolution.y) * 3.14;  // Rotation around X-axis
    float angleY = (iMouse.x / iResolution.x) * 3.14;  // Rotation around Y-axis

    // Create a combined rotation matrix using the mouse
    mat3 rotationMatrix = Ry(angleY) * Rx(angleX);

    // Adjust the camera to point at the ellipsoid center
    vec3 ellipsoidCenter = vec3(0., 0., 0.);
    vec3 ro = ellipsoidCenter + vec3(0.0, 0.0, 15.0);  // Camera positioned along the Z-axis
    vec3 rd = normalize(vec3(pixel.x, pixel.y, -1.0)); // Ray direction toward the center

    Ray ray = Ray(ro, rd);

    // Trace ray
    float t = 0.0;
    int s = 0;
    int c;
    bool hit = SphereTrace(ray, 100., t, s, c, rotationMatrix);

    // Shade background
    vec3 rgb = background(ray);

    if (hit) {
        // Position
        vec3 p = Point(ray, t);

        // Compute normal
        vec3 n = ObjectNormal(p, rotationMatrix);

        // Shade object with light
        rgb = Shade(p, n, ray, rotationMatrix);
    }

    color = vec4(rgb, 1.);
}
