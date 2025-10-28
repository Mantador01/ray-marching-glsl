// Structs for Ray and Val
struct Ray {
    vec3 o; // Origin
    vec3 d; // Direction
};

struct Val {
    float v; // Signed distance
    int c;   // Cost
};

// Noise function for deformation (for complex object)
float noise(vec3 p) {
    return fract(sin(dot(p, vec3(12.9898, 78.233, 45.543))) * 43758.5453);
}

// Compute point on ray
vec3 Point(Ray ray, float t) {
    return ray.o + t * ray.d;
}

// Ellipsoid (complex object)
Val Ellipsoid(vec3 p, vec3 c, vec3 r) {
    vec3 q = (p - c) / r; // Scale the point according to the ellipsoid radii
    return Val(length(q) - 1.0, 1);  // Assign a cost of 1 for each step
}

// Bounding Volume Sphere
Val BoundingSphere(vec3 p, vec3 c, float radius) {
    return Val(length(p - c) - radius, 1);  // Sphere SDF
}

// Object Definition (without bounding volume)
Val object(vec3 p) {
    return Ellipsoid(p, vec3(0., 0., 0.), vec3(5, 5, 5)); // Ellipsoid at center
}

// Bounding Volume Object Definition
Val boundingObject(vec3 p) {
    return BoundingSphere(p, vec3(0., 0., 0.), 5.5); // Bounding sphere around ellipsoid
}

// Ray marching parameters
const int Steps = 200;   // Number of steps
const float Epsilon = .01; // Marching epsilon

// Object normal (for shading)
vec3 ObjectNormal(vec3 p) {
    const float eps = .001;
    vec3 n;
    Val val = object(p);
    float v = val.v;
    n.x = object(vec3(p.x + eps, p.y, p.z)).v - v;
    n.y = object(vec3(p.x, p.y + eps, p.z)).v - v;
    n.z = object(vec3(p.x, p.y, p.z + eps)).v - v;
    return normalize(n);
}

// SphereTrace for Complex Object
bool SphereTrace(Ray ray, float e, out float t, out int s, out int c, bool useBoundingVolume) {
    bool h = false;

    // Start at the origin
    t = 0.0;
    c = 0;

    for (int i = 0; i < Steps; i++) {
        s = i;
        vec3 p = Point(ray, t);
        Val val;

        // Use bounding volume if specified
        if (useBoundingVolume) {
            val = boundingObject(p);  // Bounding volume
        } else {
            val = object(p);          // Direct complex object
        }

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

// Lighting and Shading
vec3 Shade(vec3 p, vec3 n, Ray eye) {
    const vec3 lp = vec3(5., 10., 25.);  // Light position
    vec3 l = normalize(lp - p);          // Light direction

    // Ambient color
    vec3 ambient = vec3(.25);

    // Phong diffuse
    vec3 diffuse = .35 * clamp(dot(n, l), 0., 1.) * vec3(1., 1., 1.);

    // Specular
    vec3 r = reflect(eye.d, n);
    vec3 specular = .15 * pow(clamp(dot(r, l), 0., 1.), 35.) * vec3(1., 1., 1.);

    return ambient + (diffuse + specular);
}

// Main image rendering function
void mainImage(out vec4 color, in vec2 pxy) {
    vec2 pixel = (-iResolution.xy + 2. * pxy) / iResolution.y;

    // Camera setup
    vec3 ro = vec3(0.0, 0.0, 15.0);  // Camera positioned along the Z-axis
    vec3 rd = normalize(vec3(pixel.x, pixel.y, -1.0)); // Ray direction toward the center

    Ray ray = Ray(ro, rd);

    // Trace ray for complex object
    float t = 0.0;
    int s = 0;
    int c = 0;
    bool hit = SphereTrace(ray, 100., t, s, c, false);  // No bounding volume for now

    // Shade background
    vec3 rgb = vec3(0.2, 0.2, 0.4);  // Background color

    if (hit) {
        // Position
        vec3 p = Point(ray, t);

        // Compute normal
        vec3 n = ObjectNormal(p);

        // Shade object with light
        rgb = Shade(p, n, ray);

        // Visualize steps/cost by modifying color
        rgb *= float(s) / float(Steps);  // The more steps, the darker
    }

    color = vec4(rgb, 1.);

    // Output the cost for each ray
    vec3 costColor = vec3(float(c) / 500.0); // Normalize cost and visualize
    color.rgb = costColor;  // Display cost in the image
}
