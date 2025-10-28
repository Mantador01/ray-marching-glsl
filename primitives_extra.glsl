struct Ray{
    vec3 o; // Origin
    vec3 d; // Direction
};

struct Val {
    float v; // Signed distance
    int c; // Cost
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

// Box (axis-aligned)
Val Box(vec3 p, vec3 c, vec3 b) {
    vec3 d = abs(p - c) - b; // Distance to the box along each axis
    return Val(min(max(d.x, max(d.y, d.z)), 0.0) + length(max(d, 0.0)), 1);
}

// Cylinder (standing vertically along y-axis)
Val Cylinder(vec3 p, vec3 c, float r, float h) {
    vec2 d = vec2(length(p.xz - c.xz) - r, abs(p.y - c.y) - h);
    return Val(min(max(d.x, d.y), 0.0) + length(max(d, 0.0)), 1);
}


// Plane (ground plane)
Val Plane(vec3 p, vec3 n, vec3 o) {
    return Val(dot((p - o), n), 1);
}


// Operators ------------------------------------------------------------------------------

// Union (already implemented)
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


// Rounded Box (SDF)
// p : point
// c : center of the box
// b : half-extents (dimensions) of the box
// r : radius of the rounded corners
Val RoundedBox(vec3 p, vec3 c, vec3 b, float r) {
    vec3 q = abs(p - c) - b;
    return Val(length(max(q, 0.0)) - r, 1);
}


// Octahedron SDF
// p : point
// c : center of the octahedron
// s : size (scale) of the octahedron
Val Octahedron(vec3 p, vec3 c, float s) {
    vec3 q = abs(p - c);
    return Val((q.x + q.y + q.z - s) * 0.57735027, 1); // sqrt(3)/3 = 0.57735027
}

Val Torus(vec3 p, vec3 center, float majorRadius, float minorRadius) {
    // Translate the point to the torus center
    vec3 q = p - center;

    // Calculate the SDF for a torus using the distance to a circular path
    float len = length(vec2(length(q.xz) - majorRadius, q.y)) - minorRadius;
    return Val(len, 1);
}

Val Capsule(vec3 p, vec3 start, vec3 end, float radius) {
    // Calculate the vector along the capsule and project the point onto this vector
    vec3 pa = p - start;
    vec3 ba = end - start;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);

    // Compute the distance from the point to the capsule's surface
    float len = length(pa - ba * h) - radius;
    return Val(len, 1);
}


// Transformations --------------------------------------------------------------------------
// Rotation matrix around x-axis
mat3 Rx(float a) {
    float sa = sin(a); 
    float ca = cos(a);
    return mat3(1.0, 0.0, 0.0, 0.0, ca, sa, 0.0, -sa, ca);
}

// Rotation matrix around z-axis
mat3 Rz(float a) {
    float sa = sin(a); 
    float ca = cos(a);
    return mat3(ca, sa, 0.0, -sa, ca, 0.0, 0.0, 0.0, 1.0);
}

// Create a ray from the camera
Ray CreateRay(vec2 m, vec2 p) {
    float a = 3.0 * 3.14 * m.x;
    float le = 3.5;

    // Camera origin
    vec3 ro = vec3(37.0, 0.0, 15.0);
    ro *= Rz(a); // Rotate the camera

    // Target point (center of the scene)
    vec3 ta = vec3(0.0, 0.0, 1.0);

    // Orthonormal frame
    vec3 w = normalize(ta - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 0.0, 1.0)));
    vec3 v = normalize(cross(u, w));
    
    // Ray direction
    vec3 rd = normalize(p.x * u + p.y * v + le * w);
    return Ray(ro, rd);
}

// Translation
Ray Translate(Ray ray, vec3 t) {
    ray.o -= t; // Translate the ray origin
    return ray;
}

// Rotation (using rotation matrix)
Ray Rotate(Ray ray, mat3 rotationMatrix) {
    ray.o = rotationMatrix * ray.o;
    ray.d = rotationMatrix * ray.d;
    return ray;
}

// Scaling
Ray Scale(Ray ray, vec3 s) {
    ray.o /= s;
    ray.d /= s; // Adjust direction for scaling
    ray.d = normalize(ray.d); // Normalize the direction after scaling
    return ray;
}

Val Cone(vec3 p, vec3 apex, vec3 base, float radius) {
    vec3 ba = base - apex;
    vec3 pa = p - apex;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    float c = length(pa - ba * h) - radius * (1.0 - h);
    return Val(c, 1);
}
Val Shape1(vec3 p) {
    // Define a larger cone with a more pronounced base and tip
    Val cone = Cone(p, vec3(-2., 0., 2.0), vec3(-2., 0., 0.), 1.5);

    // Define the torus, positioned lower and fitting closely around the cone base
    Val torus = Torus(p, vec3(-2., 0., 0.5), 1.5, 0.3);

    // Combine the cone and torus using a union
    return Union(cone, torus);
}



Val Sphere(vec3 p, vec3 center, float radius) {
    // Calculate the distance from the point to the center of the sphere
    float dist = length(p - center) - radius;
    return Val(dist, 1);
}

Val Shape2(vec3 p) {
    // Define the cylinder
    Val cylinder = Cylinder(p, vec3(2., 0., 0.), 1.0, 2.0);

    // Define the sphere closer to the cylinder, offset on the x-axis
    Val sphere = Sphere(p, vec3(3.5, 0., 0.), 1.0);

    // Combine the cylinder and sphere using a union
    return Union(cylinder, sphere);
}


Val object(vec3 p) {
    // Ground Plane at y = -3 (horizontal)
    Val ground = Plane(p, vec3(0., 0., 1.), vec3(0., 0., -3.)); // Plane on the x-z plane

    // Shape 1: Cone and Torus Assembly
    Val shape1 = Shape1(p);

    // Shape 2: Cylinder and Sphere Assembly
    Val shape2 = Shape2(p);

    // Combine both shapes with the ground
    return Union(
        Union(shape1, shape2),
        ground
    );
}








// -------------------------------------------------------------------------
// Analysis of the scalar field
const int Steps = 200; // Number of steps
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
    bool h = false;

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
float Shadow(vec3 p, vec3 n, vec3 l) {
    float t;
    int s;
    int c;
    bool hit = SphereTrace(Ray(p + Epsilon * n, l), 100., t, s, c);
    if (!hit) {
        return 1.;
    }
    return 0.;
}

// Shading and lighting
vec3 Shade(vec3 p, vec3 n, Ray eye) {
    const vec3 lp = vec3(5., 10., 25.); // Light position
    vec3 l = normalize(lp - p); // Light direction

    // Ambient color
    vec3 ambient = .25 + .25 * background(Ray(p, n));

    // Shadow computation
    float shadow = Shadow(p, n, l);

    // Phong diffuse
    vec3 diffuse = .35 * clamp(dot(n, l), 0., 1.) * vec3(1., 1., 1.);

    // Specular
    vec3 r = reflect(eye.d, n);
    vec3 specular = .15 * pow(clamp(dot(r, l), 0., 1.), 35.) * vec3(1., 1., 1.);

    vec3 c = ambient + shadow * (diffuse + specular);
    return c;
}

// Shading according to the number of steps in sphere tracing
vec3 ShadeSteps(int n, int m) {
    float t = float(n) / float(m);
    return .5 + mix(vec3(.05, .05, .5), vec3(.65, .39, .65), t);
}

// Main image rendering function
void mainImage(out vec4 color, in vec2 pxy) {
    vec2 pixel = (-iResolution.xy + 2. * pxy) / iResolution.y;

    // Mouse
    vec2 m = iMouse.xy / iResolution.xy;

    // Camera
    Ray ray = CreateRay(m, pixel);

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

    // Uncomment this line to shade image with false colors representing the number of steps
    // rgb = ShadeSteps(s, Steps);

    // Uncomment this line to shade cost
    // rgb = ShadeSteps(c, 500);
    color = vec4(rgb, 1.);
}
