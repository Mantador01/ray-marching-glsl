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

// Ellipsoid - Complex Object
Val Ellipsoid(vec3 p, vec3 c, vec3 r) {
    vec3 q = (p - c) / r; // Scale the point according to the ellipsoid radii
    return Val(length(q) - 1.0, 1); // Cost of intersection is 1
}

// Object definition (Complex Object without Bounding Volume)
Val object(vec3 p) {
    return Ellipsoid(p, vec3(0.0, 0.0, 0.0), vec3(5.0, 5.0, 5.0));  // Complex ellipsoid at the center
}

// Ray marching parameters
const int Steps = 200;   // Number of steps
const float Epsilon = 0.01; // Marching epsilon

// Object normal calculation
vec3 ObjectNormal(vec3 p) {
    const float eps = 0.001;
    vec3 n;
    Val val = object(p);
    float v = val.v;
    n.x = object(vec3(p.x + eps, p.y, p.z)).v - v;
    n.y = object(vec3(p.x, p.y + eps, p.z)).v - v;
    n.z = object(vec3(p.x, p.y, p.z + eps)).v - v;
    return normalize(n);
}

// Ray tracing directly on the complex object without bounding volume
bool SphereTraceDirect(Ray ray, float e, out float t, out int steps, out int cost) {
    bool hit = false;

    // Start at the origin
    t = 0.0;
    cost = 0;

    for (int i = 0; i < Steps; i++) {
        steps = i;
        vec3 p = Point(ray, t);
        Val val = object(p);  // Direct intersection with complex object
        float v = val.v;
        cost += val.c;  // Add the cost of each intersection check

        // Hit object
        if (v < 0.0) {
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

// Background color function
vec3 background(Ray ray) {
    return mix(vec3(0.45, 0.55, 0.99), vec3(0.65, 0.69, 0.99), ray.d.z * 0.5 + 0.5);
}

// Shading function
vec3 Shade(vec3 p, vec3 n, Ray eye) {
    const vec3 lightPos = vec3(5.0, 10.0, 25.0);  // Light position
    vec3 lightDir = normalize(lightPos - p);      // Light direction

    // Ambient and diffuse lighting
    vec3 ambient = vec3(0.25) + 0.25 * background(Ray(p, n));
    vec3 diffuse = 0.35 * max(dot(n, lightDir), 0.0) * vec3(1.0, 1.0, 1.0);

    // Specular highlights
    vec3 reflectDir = reflect(eye.d, n);
    vec3 specular = 0.15 * pow(max(dot(reflectDir, lightDir), 0.0), 35.0) * vec3(1.0);

    return ambient + diffuse + specular;
}

// Main image rendering function
void mainImage(out vec4 color, in vec2 fragCoord) {
    vec2 pixel = (-iResolution.xy + 2.0 * fragCoord) / iResolution.y;

    // Camera setup: focus on the center of the object
    vec3 cameraPos = vec3(0.0, 0.0, 15.0);
    vec3 rayDir = normalize(vec3(pixel.x, pixel.y, -1.0));

    Ray ray = Ray(cameraPos, rayDir);

    // Perform ray tracing directly on the complex object
    float t = 0.0;
    int steps = 0;
    int cost = 0;
    bool hit = SphereTraceDirect(ray, 100.0, t, steps, cost);

    // Background color
    vec3 rgb = background(ray);

    if (hit) {
        // Compute position and normal
        vec3 p = Point(ray, t);
        vec3 n = ObjectNormal(p);

        // Shade the object
        rgb = Shade(p, n, ray);

        // Display steps and cost as color (visual representation of performance)
        float normalizedSteps = float(steps) / float(Steps);
        float normalizedCost = float(cost) / float(Steps);

        // Apply exaggerated colors to highlight performance
        rgb = vec3(normalizedSteps * 2.0, 0.0, normalizedCost * 3.0);  // Use red for steps and blue for cost
    }

    // Output the color
    color = vec4(rgb, 1.0);
}
