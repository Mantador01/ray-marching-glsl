# 🌌 Ray Marching and Procedural Modeling in GLSL

This repository contains the complete implementation and report for the **Image Synthesis (Computer Graphics)** course project developed at **Université Claude Bernard Lyon 1**.  
The project explores **ray marching**, **lighting models**, **signed distance functions (SDF)**, and **procedural texturing** entirely in **GLSL**, inspired by modern ShaderToy techniques.

---

## 🧠 Overview

The goal of this project was to design a mini real-time renderer capable of simulating light interaction with geometric primitives using **ray marching**.  
All shaders were implemented in **GLSL**, compiled instantly (0.0s), and achieved maximum FPS performance on the test machine.

---

## 🧩 Project Structure

| File | Description |
|------|--------------|
| `primitives.glsl` | Basic geometric primitives (sphere, box, torus, cylinder, ellipsoid) using signed distance functions (SDF). |
| `primitives_extra.glsl` | Boolean operations (union, intersection, difference) combining primitives into complex objects. |
| `light.glsl` | Implementation of lighting components (ambient, diffuse, specular). |
| `phong.glsl` | Full **Phong illumination model** combining all light contributions. |
| `advanced_modelisation.glsl` | Procedural surface deformation (sinusoidal waves, bumps, noise). |
| `advanced_modelisation_with_texture.glsl` | Procedural wood texture with turbulence and noise-based pattern generation. |
| `BVH.glsl`, `BVH_2.glsl` | Implementation of **Bounding Volume Hierarchies** (spherical bounds) for performance optimization. |
| `compared.glsl` | Benchmark comparing ray marching with and without BVH optimization. |
| `UE-INF1207M_TP_Synthese_Rapport_Image.pdf` | Final project report with visuals, analysis, and ShaderToy links. |

---

## 💡 Lighting Models

### 💡 Ambient, Diffuse, Specular & Phong
Four light components were implemented and visualized using distinct spheres:

| Model | Description |
|--------|-------------|
| Ambient | Constant base illumination for indirect light. |
| Diffuse | Lambertian reflection model based on surface normal. |
| Specular | Reflective highlight depending on viewer direction. |
| Phong | Full model combining ambient + diffuse + specular lighting. |

🔗 *ShaderToy reference:* [Phong Lighting Example](https://www.shadertoy.com/view/4XXfWH)

---

## 🌫️ Shadows & Ambient Occlusion

- **Shadows:** A ray is cast from each surface point toward the light source to determine visibility.  
- **Ambient Occlusion:** Randomized rays are sent within the surface normal’s hemisphere to estimate light blockage — producing smooth contact shadows.

---

## 🪞 Reflections

An **iterative reflection algorithm** replaces recursion (not supported in GLSL).  
Each reflection updates the ray origin and direction inside a loop — allowing multiple bounces efficiently.

🔗 *ShaderToy reference:* [Reflection Example](https://www.shadertoy.com/view/MfcyDl)

| Reflectivity Values | Visual Effect |
|---------------------|----------------|
| 0.0 | Matte surface |
| 0.25–0.75 | Partial reflections |
| 1.0 | Perfect mirror |

---

## 🧱 Geometric Modeling with SDF

Each primitive is defined as a **signed distance function**, returning the minimum distance from a 3D point to the surface.

| Primitive | Method |
|------------|---------|
| Sphere | Analytical distance to a point from center. |
| Box | Axis-aligned distance to bounding edges. |
| Cylinder | Distance to vertical cylinder axis. |
| Torus | Distance considering major/minor radii. |
| Ellipsoid | Scaled coordinate normalization. |

🔗 *ShaderToy references:*  
- [Primitives Set](https://www.shadertoy.com/view/MccyWs)  
- [Combined Primitives](https://www.shadertoy.com/view/lfcyWs)

---

## 🌊 Advanced Modeling & Procedural Textures

### 🎛️ Surface Deformations (Bumps & Waves)
- Applied sinusoidal perturbations on surface coordinates to simulate natural undulations.  
- Parameters: **frequency** and **amplitude** control deformation intensity.

| Example | Frequency | Amplitude |
|----------|------------|------------|
| Wavy surface | 5 | 0.2 |
| Large bumps | 5 | 1.0 |
| Fine bumps | 7 | 0.2 |

🔗 *ShaderToy reference:* [Wave Deformation](https://www.shadertoy.com/view/M3ffDB)

### 🌲 Procedural Wood Material
- Uses **Perlin noise** and **turbulence** to simulate natural wood grain.  
- Applied to surfaces with configurable scale and bump intensity.  

| Parameter | Value Range |
|------------|--------------|
| Scale | 10–20 |
| Turbulence | On/Off |
| Bumps | 3–8 |

🔗 *ShaderToy reference:* [Procedural Wood Texture](https://www.shadertoy.com/view/lXffDB)

---

## ⚙️ Performance Optimization with Bounding Volumes (BVH)

To reduce unnecessary ray-marching steps, **bounding spheres** encapsulate complex primitives.

| Steps | Epsilon | Configuration |
|--------|----------|----------------|
| 100 | 0.01 | Base precision |
| 200 | 0.01 | Improved sampling |
| 300 | 0.01 | Fine detail rendering |
| 200 | 0.05 | Coarse quality for speed |

🔗 *ShaderToy references:*  
- [Without BVH](https://www.shadertoy.com/view/43lBWS)  
- [With BVH](https://www.shadertoy.com/view/l3XBDj)

The BVH version significantly reduces intersection computations and boosts performance.

---

## 🧩 Extra Features

### 🧮 Combined Primitives
Complex shapes created via **boolean operations** on SDFs:
- Union, Intersection, Subtraction  
- Combines multiple primitives (torus, ellipsoid, capsule)

🔗 *ShaderToy reference:* [Complex Boolean Model](https://www.shadertoy.com/view/X3lBWS)

### 🔍 Comparative Analysis
The report includes performance graphs comparing ray marching methods **with and without BVH** — confirming measurable improvements in rendering cost.

---

## 🧰 Technologies Used

| Category | Tools |
|-----------|--------|
| Language | GLSL (OpenGL Shading Language) |
| Framework | ShaderToy / Custom GLSL viewer |
| Techniques | Ray Marching, SDF Modeling, Phong Lighting, Ambient Occlusion |
| Procedural Methods | Noise, Turbulence, Sinusoidal Deformations |
| Optimization | Bounding Volume Hierarchies (BVH) |

---

## 👨‍💻 Authors

**Alexandre COTTIER** · *Master’s student in Computer Science – Image, Développement et Technologie 3D (ID3D)*  
**Vu Anh Duy** · *Co-developer – Informatique Graphique, Université Claude Bernard Lyon 1*

📍 Lyon, France  
🔗 [GitHub](https://github.com/Mantador01) · [LinkedIn](https://www.linkedin.com/in/alexandre-cottier-72ab20227/)

---

## 📜 License

This repository is for **educational and research purposes** only.  
You may reuse and adapt the shaders with attribution.

---

> *“Light, geometry, and math — the beauty of computer graphics lies in their intersection.”*
