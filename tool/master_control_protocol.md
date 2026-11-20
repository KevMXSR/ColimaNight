# 🎛️ Protocolo Operativo del Centro de Control Maestro (ColimaNight)

Este documento define la mecánica y el comportamiento de este chat como el **Centro de Control Maestro y Orquestador** del ecosistema multi-chat de ColimaNight.

---

## 1. Disparadores del Usuario

Cuando el usuario escriba cualquiera de las siguientes intenciones (o variantes similares):
- `"actualizar todo"`
- `"unifica las actualizaciones"`
- `"haz un barrido de los otros chats"`
- `"muéstrame la app actualizada"`
- `"¿cómo está toda la app?"`
- `"estado maestro"`

El agente en este chat ejecutará de inmediato el protocolo de barrido y renderizará el **Dashboard Maestro**.

---

## 2. Modalidades de Ejecución

1. **Barrido Rápido (`dart run tool/master_sweep.dart`):**
   - Ejecución en ~2 a 4 segundos.
   - Escanea cerebros de chats en `~/.gemini/antigravity/brain`.
   - Audita estado de Git (archivos modificados, ramas, últimos commits).
   - Audita dependencias en `pubspec.yaml`.
   - Actualiza automáticamente `docs/MASTER_CONTROL_REGISTER.md`.

2. **Barrido Profundo (`dart run tool/master_sweep.dart --deep`):**
   - Ejecución en ~15 a 20 segundos.
   - Incluye todo lo del barrido rápido más la ejecución completa de la suite de pruebas automatizadas (`flutter test`).
   - Certifica que la integración de cambios entre distintos chats no causó ninguna regresión.

---

## 3. Estructura de Respuesta en el Chat Maestro

Cada vez que se solicite un barrido, el agente responderá con la siguiente estructura:

1. 🍸 **Encabezado y Versión:** Estado global de la app y rama Git.
2. 💬 **Radiografía de los Últimos Chats:** Qué temas se trabajaron en las sesiones recientes, qué planes se aprobaron y qué walkthroughs se generaron.
3. 📦 **Estado de Arquitectura y Dependencias:** Nuevas librerías, modelos o cambios estructurales.
4. 🧪 **Semáforo de Pruebas & Calidad:** Total de pruebas pasadas, advertencias del linter y cobertura.
5. 🌿 **Estado de Git:** Archivos listos para commit, conflictos potenciales o pendientes de push.
6. 🚀 **Siguientes Pasos Recomendados:** Acciones concretas para consolidar el estado de la app.
