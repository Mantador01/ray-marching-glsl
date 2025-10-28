// ShaderToy code

// Nombre maximum de sphères
const int NUM_SPHERES = 4;

// Données des sphères
vec3 spherePositions[NUM_SPHERES];
float sphereRadii[NUM_SPHERES];
int sphereSteps[NUM_SPHERES];

// Fonction pour initialiser les sphères
void initSpheres() {
    spherePositions[0] = vec3(-2.5, 0.0, 0.0);
    sphereRadii[0] = 1.0;
    sphereSteps[0] = 1; // Étape 1 : Composante ambiante uniquement

    spherePositions[1] = vec3(-0.0, 0.0, 0.0);
    sphereRadii[1] = 1.0;
    sphereSteps[1] = 2; // Étape 2 : Composante diffuse uniquement

    spherePositions[2] = vec3(2.5, 0.0, 0.0);
    sphereRadii[2] = 1.0;
    sphereSteps[2] = 3; // Étape 3 : Composante spéculaire uniquement

    spherePositions[3] = vec3(5, 0.0, 0.0);
    sphereRadii[3] = 1.0;
    sphereSteps[3] = 4; // Étape 4 : Modèle de Phong complet
}

// Fonction de hachage pour les nombres pseudo-aléatoires
float hash(vec2 p)
{
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// Fonction d'intersection rayon-sphère pour une sphère unique
float sphereIntersect(vec3 ro, vec3 rd, vec3 center, float radius)
{
    vec3 oc = ro - center;
    float b = dot(oc, rd);
    float c = dot(oc, oc) - radius * radius;
    float h = b * b - c;
    if (h < 0.0) return -1.0;
    return -b - sqrt(h);
}

// Fonction pour l'intersection avec la scène (plusieurs sphères)
float sceneIntersect(vec3 ro, vec3 rd, out vec3 hitPos, out vec3 normal, out int sphereIndex)
{
    float tMin = 1e20;
    sphereIndex = -1;
    for (int i = 0; i < NUM_SPHERES; i++)
    {
        float t = sphereIntersect(ro, rd, spherePositions[i], sphereRadii[i]);
        if (t > 0.0 && t < tMin)
        {
            tMin = t;
            sphereIndex = i;
        }
    }

    if (sphereIndex == -1)
        return -1.0;

    hitPos = ro + rd * tMin;
    normal = normalize(hitPos - spherePositions[sphereIndex]);
    return tMin;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    initSpheres();

    // Normalisation des coordonnées
    vec2 uv = fragCoord.xy / iResolution.xy * 2.0 - 1.0;
    uv.x *= iResolution.x / iResolution.y;

    // Temps pour l'animation
    float time = iTime * 0.5;

    // Configuration de la caméra
    float radius = 8.0;
    vec3 ro = vec3(sin(time) * radius, 2.0, cos(time) * radius);
    vec3 lookAt = vec3(0.0, 0.0, 0.0);
    vec3 rd = normalize(lookAt - ro);

    // Axes de la caméra
    vec3 up = vec3(0.0, 1.0, 0.0);
    vec3 right = normalize(cross(up, rd));
    up = cross(rd, right);

    // Ajustement de la direction du rayon avec les coordonnées de l'écran
    rd = normalize(rd + uv.x * right + uv.y * up);

    // Variables pour le traçage des rayons
    vec3 finalColor = vec3(0.0);
    vec3 currentOrigin = ro;
    vec3 currentDirection = rd;

    // Intersection avec la scène
    vec3 hitPos, normal;
    int sphereIndex;
    float t = sceneIntersect(currentOrigin, currentDirection, hitPos, normal, sphereIndex);

    if (t > 0.0)
    {
        // Propriétés du matériau
        vec3 ambientColor = vec3(0.1);
        vec3 diffuseColor = vec3(0.6, 0.7, 0.8);
        vec3 specularColor = vec3(1.0);
        float shininess = 32.0;

        // Déterminer l'étape en fonction de la sphère touchée
        int step = sphereSteps[sphereIndex];

        // Lumière
        vec3 lightPos = vec3(5.0, 5.0, 5.0);
        vec3 lightDir = normalize(lightPos - hitPos);

        // Initialiser la couleur à zéro
        vec3 color = vec3(0.0);

        // Composante ambiante
        if (step == 1 || step == 4)
        {
            vec3 ambient = ambientColor;
            color += ambient;
        }

        // Composante diffuse
        if (step == 2 || step == 4)
        {
            vec3 diffuse = diffuseColor * max(dot(normal, lightDir), 0.0);
            color += diffuse;
        }

        // Composante spéculaire
        if (step == 3 || step == 4)
        {
            vec3 viewDir = normalize(-currentDirection);
            vec3 reflectDir = reflect(-lightDir, normal);
            vec3 specular = specularColor * pow(max(dot(viewDir, reflectDir), 0.0), shininess);
            color += specular;
        }

        finalColor = color;
    }
    else
    {
        // Couleur de fond
        vec3 backgroundColor = vec3(0.5, 0.7, 1.0);
        float gradient = 0.5 * (currentDirection.y + 1.0);
        backgroundColor = mix(vec3(1.0, 1.0, 1.0), backgroundColor, gradient);

        finalColor = backgroundColor;
    }

    fragColor = vec4(finalColor, 1.0);
}
