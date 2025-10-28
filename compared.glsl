// Structs for Ray and Val
struct Ray {
    vec3 o; // Origin
    vec3 d; // Direction
};

struct Val {
    float v; // Signed distance
    int c;   // Cost
};

// Compute point on ray
vec3 Point(Ray ray, float t) {
    return ray.o + t * ray.d;
}

// Primitives ------------------------------------------------------------------------------

// Ellipsoid
Val Ellipsoid(vec3 p, vec3 c, vec3 r) {
    vec3 q = (p - c) / r; // Scale the point according to the ellipsoid radii
    return Val(length(q) - 1.0, 1);
}

// Capsule SDF
Val Capsule(vec3 p, vec3 a, vec3 b, float r) {
    vec3 pa = p - a;
    vec3 ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    vec3 q = pa - h * ba;
    return Val(length(q) - r, 1);
}

// Torus SDF
Val Torus(vec3 p, vec3 center, vec2 t) {
    vec3 q = p - center; // Shift to the torus center
    vec2 qxz = vec2(length(vec2(q.x, q.z)) - t.x, q.y); // Flatten to x-z plane
    return Val(length(qxz) - t.y, 1);
}

// Plane (ground plane)
Val Plane(vec3 p, vec3 n, vec3 o) {
    return Val(dot((p - o), n), 1);
}

// Operators ------------------------------------------------------------------------------

// Union
Val Union(Val a, Val b) {
    return Val(min(a.v, b.v), a.c + b.c + 1);
}

// Difference
Val Difference(Val a, Val b) {
    return Val(max(a.v, -b.v), a.c + b.c + 1);
}

// Intersection
Val Intersection(Val a, Val b) {
    return Val(max(a.v, b.v), a.c + b.c + 1);
}

// Object Definition with Boolean Operations
Val object(vec3 p) {
    // Define centers and dimensions of objects
    vec3 centerEllipsoid = vec3(0.0, 0.0, 0.0);
    vec3 centerTorus = vec3(2.0, 0.0, 0.0);
    vec3 pointA = vec3(0.0, -2.0, 0.0);
    vec3 pointB = vec3(0.0, 2.0, 0.0);

    // Shape 1: Ellipsoid
    Val ellipsoid = Ellipsoid(p, centerEllipsoid, vec3(2.0, 2.0, 2.0));
    
    // Shape 2: Torus
    Val torus = Torus(p, centerTorus, vec2(1.5, 0.5)); // Torus with R=1.5, r=0.5

    // Shape 3: Capsule
    Val capsule = Capsule(p, pointA, pointB, 1.0); // Capsule between pointA and pointB

    
    // Boolean Intersection between ellipsoid and torus
    Val finalObject = Intersection(ellipsoid, torus);

    return finalObject;
}

// -------------------------------------------------------------------------
// Ray marching parameters
const int Steps = 200;   // Number of steps
const float Epsilon = .01; // Marching epsilon

// Object normal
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

// Trace ray using ray marching
bool SphereTrace(Ray ray, float e, out float t, out int s, out int c) {
    bool hit = false;

    // Start at the origin
    t = 0.0;
    c = 0;

    for (int i = 0; i < Steps; i++) {
        s = i;
        vec3 p = Point(ray, t);
        Val val = object(p);
        float v = val.v;
        c += val.c;

        // Hit object
        if (v < 0.) {
            hit = true;
            break;
        }

        // Move along ray
        t += max(Epsilon, v);

        // Escape if marched too far away
        if (t > e) {
            break;
        }
    }
    return hit;
}

// Lighting and Shading ------------------------------------------------------------------
// Background color
vec3 background(Ray ray) {
    return mix(vec3(.45, .55, .99), vec3(.65, .69, .99), ray.d.z * .5 + .5);
}

// Shadowing
float Shadow(vec3 p, vec3 n, vec3 l) {
    float t;
    int s;
    int c;
    bool hit = SphereTrace(Ray(p + Epsilon * n, l), 100., t, s, c);
    if (!hit) {
        return 1.0;
    }
    return 0.0;
}

// Shading and lighting
vec3 Shade(vec3 p, vec3 n, Ray eye) {
    const vec3 lp = vec3(5., 10., 25.);  // Light position
    vec3 l = normalize(lp - p);          // Light direction

    // Ambient color
    vec3 ambient = .25 + .25 * background(Ray(p, n));

    // Shadow computation
    float shadow = Shadow(p, n, l);

    // Phong diffuse
    vec3 diffuse = .35 * clamp(dot(n, l), 0., 1.) * vec3(1., 1., 1.);

    // Specular
    vec3 r = reflect(eye.d, n);
    vec3 specular = .15 * pow(clamp(dot(r, l), 0., 1.), 35.) * vec3(1., 1., 1.);

    return ambient + shadow * (diffuse + specular);
}

// Main image rendering function
void mainImage(out vec4 color, in vec2 fragCoord) {
    vec2 pixel = (-iResolution.xy + 2. * fragCoord) / iResolution.y;

    // Adjust the camera to better frame the object
    vec3 ro = vec3(0.0, 0.0, 7.0);  // Move camera further back
    vec3 rd = normalize(vec3(pixel.x, pixel.y, -1.0)); // Ray direction

    Ray ray = Ray(ro, rd);

    // Trace ray
    float t = 0.0;
    int s = 0;
    int c;
    bool hit = SphereTrace(ray, 100., t, s, c);

    // Shade background
    vec3 rgb = background(ray);

    if (hit) {
        // Position
        vec3 p = Point(ray, t);

        // Compute normal
        vec3 n = ObjectNormal(p);

        // Shade object with light
        rgb = Shade(p, n, ray);
    }

    color = vec4(rgb, 1.0);
}
