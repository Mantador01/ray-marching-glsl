#define PI 3.14159265359

// Nombre de sphères
const int NUM_SPHERES = 2;

// Données des sphères
vec3 spherePositions[NUM_SPHERES];
float sphereRadii[NUM_SPHERES];
bool sphereHasAmbientOcclusion[NUM_SPHERES];
bool sphereIsReflective[NUM_SPHERES]; // Indique si le matériau est réfléchissant

// Initialiser les sphères
void initSpheres() {
    // Sphère mate avec occlusion ambiante
    spherePositions[0] = vec3(-2.0, 0.0, 0.0);
    sphereRadii[0] = 3.0;
    sphereHasAmbientOcclusion[0] = true;
    sphereIsReflective[0] = false; // Matériau mat

    // Sphère réfléchissante sans occlusion ambiante
    spherePositions[1] = vec3(4.5, 0.0, 0.0);
    sphereRadii[1] = 4.0;
    sphereHasAmbientOcclusion[1] = false;
    sphereIsReflective[1] = true; // Matériau réfléchissant
}

// Fonction pour générer des nombres pseudo-aléatoires
float rand(float seed)
{
    return fract(sin(seed) * 43758.5453123);
}

// Générer un point aléatoire sur une hémisphère orientée par la normale
vec3 hemiSpherePoint(vec3 normal, float seed)
{
    float theta = 2.0 * PI * rand(seed);
    float cosPhi = rand(seed + 1.0);
    float sinPhi = sqrt(1.0 - cosPhi * cosPhi);

    // Créer un système de coordonnées
    vec3 zAxis = normal;
    vec3 xAxis = normalize(abs(normal.x) < 0.999 ? cross(normal, vec3(1.0, 0.0, 0.0)) : cross(normal, vec3(0.0, 1.0, 0.0)));
    vec3 yAxis = cross(zAxis, xAxis);

    vec3 x = cos(theta) * xAxis;
    vec3 y = sin(theta) * yAxis;
    vec3 horizontal = (x + y) * sinPhi;
    vec3 z = cosPhi * zAxis;
    vec3 p = normalize(horizontal + z);

    return p;
}

// Intersection rayon-sphère
float sphereIntersect(vec3 ro, vec3 rd, vec3 center, float radius)
{
    vec3 oc = ro - center;
    float b = dot(oc, rd);
    float c = dot(oc, oc) - radius * radius;
    float h = b * b - c;
    if (h < 0.0) return -1.0;
    return -b - sqrt(h);
}

// Intersection rayon-plan
float planeIntersect(vec3 ro, vec3 rd, vec3 planeNormal, float planeOffset)
{
    float denom = dot(planeNormal, rd);
    if (abs(denom) > 0.0001)
    {
        float t = -(dot(planeNormal, ro) + planeOffset) / denom;
        return t > 0.0 ? t : -1.0;
    }
    return -1.0;
}

// Intersection avec la scène (sphères et plan)
float sceneIntersect(vec3 ro, vec3 rd, out vec3 hitPos, out vec3 normal,
                     out int objectID)
{
    float tMin = 1e20;
    objectID = -1; // -1: rien, 0 à NUM_SPHERES-1: sphères, 100: plan

    // Intersection avec les sphères
    for (int i = 0; i < NUM_SPHERES; i++)
    {
        float t = sphereIntersect(ro, rd, spherePositions[i], sphereRadii[i]);
        if (t > 0.0 && t < tMin)
        {
            tMin = t;
            objectID = i;
        }
    }

    // Intersection avec le plan (y = -1.0)
    float tPlane = planeIntersect(ro, rd, vec3(0.0, 1.0, 0.0), 1.0); // y = -1.0
    if (tPlane > 0.0 && tPlane < tMin)
    {
        tMin = tPlane;
        objectID = 100; // ID pour le plan
    }

    if (objectID == -1)
        return -1.0;

    hitPos = ro + rd * tMin;

    if (objectID == 100)
    {
        normal = vec3(0.0, 1.0, 0.0); // Normale du plan
    }
    else
    {
        normal = normalize(hitPos - spherePositions[objectID]);
    }

    return tMin;
}

// Calcul des ombres
float shadowCalculation(vec3 pos, vec3 normal, vec3 lightDir, float lightDistance)
{
    vec3 shadowOrigin = pos + normal * 0.001;
    vec3 tempPos, tempNormal;
    int tempID;
    float t = sceneIntersect(shadowOrigin, lightDir, tempPos, tempNormal, tempID);
    if (t > 0.0 && t < lightDistance)
        return 0.0; // Dans l'ombre
    else
        return 1.0; // Éclairé
}

// Calcul de l'occlusion ambiante
float ambientOcclusion(vec3 pos, vec3 normal)
{
    float li = 0.0;
    float count = 0.0;
    float samples = 48.0;
    float Epsilon = 0.001;
    float AOradius = 2.5;
    for(float i = 0.0; i < samples; i++)
    {
        float seed = dot(pos + normal * i, vec3(12.9898,78.233,37.719));
        vec3 dir = hemiSpherePoint(normal, seed + i * 100.0);
        vec3 aoOrigin = pos + normal * Epsilon;
        vec3 tempPos, tempNormal;
        int tempID;
        float t = sceneIntersect(aoOrigin, dir, tempPos, tempNormal, tempID);
        float dist = t > 0.0 ? t : 1e10;
        li += dot(dir, normal) * smoothstep(0.0, AOradius, dist);
        count += dot(dir, normal);
    }
    return sqrt(li / count);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    initSpheres();

    // Normalisation des coordonnées
    vec2 uv = fragCoord.xy / iResolution.xy * 2.0 - 1.0;
    uv.x *= iResolution.x / iResolution.y;

    // Configuration de la caméra fixe ou contrôlée par la souris
    vec3 ro = vec3(0.0, 5.0, 20.0); // Position de la caméra reculée pour voir les grandes sphères
    vec3 lookAt = vec3(1.0, 0.0, 0.0); // Point que la caméra regarde

    // Contrôle de la caméra avec la souris
    if (iMouse.z > 0.0) // Si la souris est cliquée
    {
        // Normaliser les coordonnées de la souris
        vec2 mouse = iMouse.xy / iResolution.xy;
        float theta = (mouse.x - 0.5) * 2.0 * PI; // Angle horizontal
        float phi = (mouse.y - 0.5) * PI; // Angle vertical

        // Limiter l'angle vertical pour éviter les retournements
        phi = clamp(phi, 0.01, 3.13);

        // Calcul de la position de la caméra en coordonnées sphériques
        float radius = 20.0;
        ro.x = radius * sin(phi) * sin(theta) + lookAt.x;
        ro.y = radius * cos(phi) + lookAt.y;
        ro.z = radius * sin(phi) * cos(theta) + lookAt.z;
    }

    vec3 rd = normalize(lookAt - ro);

    // Axes de la caméra
    vec3 up = vec3(0.0, 1.0, 0.0);
    vec3 right = normalize(cross(up, rd));
    up = cross(rd, right);

    // Ajustement de la direction du rayon avec les coordonnées de l'écran
    rd = normalize(rd + uv.x * right + uv.y * up);

    // Variables pour le traçage des rayons
    vec3 color = vec3(0.0);
    vec3 throughput = vec3(1.0);

    vec3 currentOrigin = ro;
    vec3 currentDirection = rd;

    // Limite de profondeur pour les réflexions
    int maxDepth = 1;

    for (int depth = 0; depth <= maxDepth; depth++)
    {
        vec3 hitPos, normal;
        int objectID;
        float t = sceneIntersect(currentOrigin, currentDirection, hitPos, normal,
                                 objectID);

        if (t > 0.0)
        {
            // Couleurs
            vec3 ambientColor = vec3(0.2, 0.2, 0.2); // Lumière ambiante faible
            vec3 diffuseColor = vec3(0.6, 0.7, 0.8); // Couleur de base

            // Direction de la lumière
            vec3 lightPos = vec3(30.0 * sin(iTime), 30.0, 30.0 * cos(iTime));
            vec3 lightDir = normalize(lightPos - hitPos);
            float lightDistance = length(lightPos - hitPos);

            // Composante diffuse
            float diff = max(dot(normal, lightDir), 0.0);
            vec3 diffuse = diffuseColor * diff;

            // Calcul des ombres
            float shadow = shadowCalculation(hitPos, normal, lightDir, lightDistance);

            // Initialiser la couleur avec l'ambiant et la diffuse modifiée par l'ombre
            vec3 localColor = ambientColor + diffuse * shadow;

            if (objectID == 100)
            {
                // Matériau du plan
                ambientColor = vec3(0.2, 0.2, 0.2); // Lumière ambiante faible
                diffuseColor = vec3(0.8, 0.8, 0.8); // Couleur grise pour le plan

                // Composante diffuse
                diff = max(dot(normal, lightDir), 0.0);
                diffuse = diffuseColor * diff;

                // Calcul des ombres pour le plan
                shadow = shadowCalculation(hitPos, normal, lightDir, lightDistance);

                // Couleur finale du plan
                localColor = ambientColor + diffuse * shadow;

                // Accumuler la couleur et arrêter le traçage
                color += throughput * localColor;
                break;
            }
            else
            {
                int sphereIndex = objectID;

                // Occlusion ambiante
                if (sphereHasAmbientOcclusion[sphereIndex])
                {
                    float ao = ambientOcclusion(hitPos, normal);
                    localColor *= ao;
                }

                // Vérifier si le matériau est réfléchissant
                if (sphereIsReflective[sphereIndex] && depth < maxDepth)
                {
                    // Mettre à jour le rayon pour la réflexion
                    currentOrigin = hitPos + normal * 0.001;
                    currentDirection = reflect(currentDirection, normal);

                    // Mélanger la couleur locale avec la couleur réfléchie
                    color += throughput * localColor * 0.2; // 20% de la couleur locale
                    throughput *= 0.8; // 80% pour la réflexion
                }
                else
                {
                    // Accumuler la couleur et arrêter le traçage
                    color += throughput * localColor;
                    break;
                }
            }
        }
        else
        {
            // Couleur de fond
            vec3 backgroundColor = vec3(0.5, 0.7, 1.0);
            float gradient = 0.5 * (currentDirection.y + 1.0);
            backgroundColor = mix(vec3(1.0, 1.0, 1.0), backgroundColor, gradient);

            color += throughput * backgroundColor;
            break;
        }
    }

    // Correction gamma
    color = pow(color, vec3(1.0 / 2.2));

    fragColor = vec4(color, 1.0);
}
