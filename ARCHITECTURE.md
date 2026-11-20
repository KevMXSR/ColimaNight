# 🍸 ColimaNight — Arquitectura Frontend & Sistema de Diseño (Flutter)

Plataforma móvil nocturna de descubrimiento en tiempo real para jóvenes de 18-35 años en la zona conurbada de **Colima y Villa de Álvarez**.

---

## 1. 🎨 Sistema de Diseño "Cyber-Night / Neon Clubbing"

### 1.1 Paleta de Color Dark Mode
| Nombre Token | Hex / Valor | Significado & Uso |
| :--- | :--- | :--- |
| `background` | `#0A0A0F` | Fondo obsidiana espacial profundo (ahorro OLED, alta inmersión nocturna) |
| `surface` | `#13131F` | Superficie de paneles y modales secundarios |
| `surfaceElevated` | `#1B1B2C` | Tarjetas y contenedores elevados |
| `neonViolet` | `#8A2BE2` | Morado neón electrizante (color de marca principal) |
| `neonCyan` | `#00F0FF` | Cyan ciberpunk (energía, rutas tipo Uber/DiDi, botones activos) |
| `neonMagenta` | `#FF007F` | Magenta clubbing (resplandores Hot Right Now, música en vivo) |
| `neonAmber` | `#FFB800` | Dorado ámbar (estatus VIP, ratings y recomendaciones exclusivas) |
| `neonRedAlert` | `#FF3366` | Rojo neón (aforo crítico 85%+, alta afluencia, beacon en vivo) |
| `neonGreen` | `#00FF88` | Verde neón (aforo fluido, promociones 2x1 inmediatas) |
| `glassFill` | `rgba(255,255,255,0.09)` | Relleno translúcido para efecto Glassmorphism |
| `glassBorder` | `rgba(255,255,255,0.20)` | Borde fino reflectante con refracción de luz |

### 1.2 Tipografía Sugerida
- **Titulares & Contadores:** Google Fonts `Syne` y `Space Grotesk` (estética futurista, robusta y disruptiva para carteleras nocturnas).
- **Cuerpo & Lectura de interfaz:** Google Fonts `Outfit` (limpia, geométrica, legibilidad óptima en ambientes de poca iluminación).

### 1.3 Efecto Glassmorphism & Microanimaciones
- **Desprestigio de fondo:** `BackdropFilter` con `ImageFilter.blur(sigmaX: 16, sigmaY: 16)`.
- **Bordes de refracción:** Degradado linear blanco sutil (`0.08` a `0.02`) con ancho de 1.2px.
- **Aura Pulsante (`PulsingGlow`):** Animación infinita con curva `easeInOut` que interpola el radio de desenfoque de 8px a 24px y la escala a 1.025x en los lugares destacados.

### 1.4 Jerarquía Oficial de Logotipos & Marca
1. **Logotipo Oficial Primario — "Tropical Lounge & Coctelería de Autor":**
   - **Ruta del Activo:** `assets/images/logo_colimanight_primary.png` (y alias `logo_colimanight_official.png`).
   - **Composición:** Copa de cóctel y hojas de palma tropical en trazo neón continuo con degradado magenta (`#FF007F`), violeta (`#8A2BE2`) y ámbar (`#FFB800`) sobre fondo obsidiana espacial.
   - **Casos de Uso:** Icono de la aplicación, pantalla de carga/splash, header principal en redes sociales, favicon web e identidad de marca general.
2. **Logotipo Oficial Secundario — "Monograma Luxury 'CN' & Silueta Volcán de Colima":**
   - **Ruta del Activo:** `assets/images/logo_colimanight_secondary.png`.
   - **Composición:** Monograma geométrico entrelazado 'C' y 'N' en cyan neón (`#00F0FF`) y violeta (`#8A2BE2`), con la silueta luminiscente y equilibrada del Volcán de Colima en su centro negativo.
   - **Casos de Uso:** Base oficial para publicidad secundaria, campañas segmentadas VIP, marcas de agua, flyers de eventos patrocinados, pases exclusivos y sellos de verificación física.

### 1.5 Ecosistema de Creatividades & Marketing Digital
- **Cartelera Digital / Flyer Interactivo (`docs/flyer.html` & `lib/.../nightlife_digital_flyer_card.dart`):** Banner deslizable y colapsable en el feed principal y micrositio web promocional para compartir por WhatsApp y redes sociales.
- **Póster Minimalista Suizo (`colimanight_minimalist_poster.html`):** Formato editorial con coordenadas geográficas y código QR para exhibición en barras y accesos de los 22 establecimientos.
- **Plantilla Instagram Stories 9:16 (`colimanight_instagram_story_ad_secondary.png`):** Banner vertical publicitario de alta resolución con el logotipo secundario, titulares VIP y llamado a la acción deslizable.

### 1.6 Fondos Dinámicos de la Aplicación (`DynamicBrandBackground`)
- **Pantalla Principal (`DiscoveryFeedView`):** Utiliza el **Logotipo Oficial Primario** (`BrandBackgroundType.primaryLogo`) en un fondo fijo con respiración sutil neón (`1.0` a `1.03x`), resplandores magenta y cyan, y viñeta gradual de absorción (`#D906070B` a `#F506070B`) que garantiza un contraste del 100% en las tarjetas y textos.
  - **Dimensionamiento Colosal de Pantalla Completa (Opción 1):** Dimensionado responsivo que abarca prácticamente la totalidad de la altura de la pantalla en móviles (**820 a 960 dp**, ~96% del alto del teléfono) y de **1200 a 1600 dp** en desktop/web (hasta ~85% del ancho de ventana) dentro de un `OverflowBox` perfectamente centrado (`Alignment.center`), con opacidad base calibrada en `0.24` para una presencia visual envolvente, prominente y nítida de la copa de autor, la luna y palmeras neón sin comprometer el texto o la usabilidad de las tarjetas.
- **Pantallas Secundarias & Modales (`WeeklyEventsSheet`):** Utilizan el **Mapa Neón Cartográfico de Colima** (`BrandBackgroundType.neonMapSecondary` / `colima_neon_map_bg.png`) con respiración suave y desenfoque oscuro.
- **Optimización de Rendimiento:** Aislado mediante `RepaintBoundary` para asegurar 60/120 FPS sin consumo extra de batería.

---

## 2. 📱 Catálogo Oficial de Establecimientos (22 Puntos Verificados)

1. **'El Guachi'**:
   - Dirección: Calle Ignacio Sandoval 1943, Paseo de la Cantera, Colima (Lat: 19.2631, Lng: -103.7043).
   - Sin referencias a Villa de Álvarez ni Tercer Anillo.
   - Cero menciones históricas ni de reapertura.
   - 1 frase concisa: *"Club nocturno sobre Ignacio Sandoval con DJ sets, audio envolvente y coctelería."*
2. **Cervecería de la Costa (8 sucursales oficiales Google Maps)**:
   - Costa Tercer Anillo (19.2828, -103.7325)
   - Costa San Fernando (19.2522, -103.7206)
   - Costa Ignacio Sandoval (19.2605, -103.7064)
   - Costa Pablo Silva, VDA (19.2664, -103.7491)
   - Costa Venustiano Carranza (19.2800, -103.7124)
   - Costa La Paz (19.2674, -103.7170)
   - Costa Griselda Álvarez, VDA (19.2750, -103.7510)
   - Costa Santa Fe (19.2892, -103.7250)
3. **Estación Colimita (2 sucursales oficiales Google Maps)**:
   - Estación Colimita Andador Centro (19.2439, -103.7275)
   - Estación Colimita Constitución (19.2578, -103.7158)
4. **Locales Centro**:
   - DMT Rock Bar (Degollado 28) (19.2430, -103.7270)
   - Dos Puntos (Degollado 34) (19.2432, -103.7272)
   - El Taurino (Filomeno Medina 12) (19.2445, -103.7295)
   - La Puerta Bar (27 de Septiembre 135) (19.2450, -103.7265)
   - Low Social Club (Calle Miguel Hidalgo 165) (19.2410, -103.7256)
5. **Locales Sandoval**:
   - Almada Cantina (Ignacio Sandoval 1906) (19.2625, -103.7048)
   - El Gustito (Ignacio Sandoval 1866) (19.2618, -103.7055)
6. **Otros Puntos Conurbados**:
   - La Regional (Sevilla del Río 534) (19.2542, -103.7180)
   - La Chintola (Blvd. Camino Real) (19.2460, -103.7100)
   - Santo Mezcal (Constitución 1999) (19.2615, -103.7120)
   - Taverna NY Pizza (Venustiano Carranza 1310) (19.2720, -103.7185)

7. **Easter Egg Exclusivo de Mapa — Barezzito (In Memoriam)**:
   - Eliminado por completo del Feed principal y buscador de locales.
   - Ubicación exacta real: Av. Constitución 1450, Jardines Vista Hermosa III, Colima (Lat: 19.2524, Lng: -103.7210).
   - Interacción discreta: Pin minimalista con etiqueta flotante que alterna secuencialmente cada toque entre `'💀'`, `'RIP'` y `'In Memoriam'` sin desplegar bottom sheet comercial.

*Nota de fidelidad de datos:* Cero mesas VIP inventadas (`isVipPresent: false` en taprooms, rock bars, pizzerías y cantinas).

---

## 3. 🔐 Fase 1: Autenticación, Telemetría de Presencia y Monetización

### 3.1 Autenticación 100% Real & Modo Invitado (`lib/features/auth/`)
- **Cero Perfiles Simulados o Falsos:** Se prohíbe terminantemente cualquier cuenta de prueba, perfil prefabricado o selector simulado por la aplicación.
- **Modo Invitado (Guest):** Acceso libre, frictionless y 100% anónimo (`UserModel.guest()`) sin pantallas forzadas ni contraseñas.
- **Vinculación Oficial Externa (`LaunchMode.externalApplication`):** Apertura en ventana emergente / navegador externo de las plataformas oficiales de autorización:
  - Google OAuth (`accounts.google.com`) con parámetro `prompt=select_account`.
  - Facebook Login OAuth (`facebook.com/v19.0/dialog/oauth`).
  - Instagram Authorization OAuth (`api.instagram.com/oauth/authorize`).
  Aprovecha las sesiones activas en el dispositivo sin requerir tecleo de credenciales en la app.

### 3.2 Telemetría de Presencia Inteligente & Geocerca Estricta (40 Metros)
- **Geocerca de Proximidad 40m (`ColimaGeoConstants.proofOfProximityRadiusMeters = 40.0`):** Máxima fidelidad y precisión para certificar que el usuario está físicamente presente dentro del local antes de habilitar el check-in o incrementar la presencia verificada.
- **Sistema Smart Vibe en `NeonBadge`:** Eliminación total de cifras bajas y desmotivantes (`0 en vivo`, `1 en vivo`, `2 en vivo`).
  - `count <= 0`: Muestra insignia ambiental `"MÚSICA & BARRA"` con violeta neón.
  - `count < 5`: Muestra `"PRIMEROS ASISTENTES"` con cian neón.
  - `count < 20`: Muestra `"TOMANDO RITMO"` con resplandor ámbar/fuego.
  - `count >= 20`: Muestra presencia comunitaria verificada `"$count+ EN VIVO (40M)"`.
- **Sistema de Check-In Activo (`lib/features/checkin/`):**
  - Registro de cercanía en primer plano con TTL estricto de 2 horas.
  - Medallas digitales gamificadas (Pionero de la Noche, Clubber Verificado, VIP Explorer).
  - Cero permisos abusivos de segundo plano (`ACCESS_BACKGROUND_LOCATION`), preservando la aprobación inmediata en Google Play.

### 3.3 Apoyo Comunitario al Estilo Patreon (`lib/features/monetization/`)
- **Transparencia Total:** Justificación clara sobre el financiamiento de servidores en tiempo real, cartografía y monitoreo de seguridad.
- **Niveles de Apoyo:**
  - $25 MXN: Cerveza Virtual 🍺 (Insignia Supporter Bronce).
  - $50 MXN: Ronda de Shots 🥃 (Insignia Supporter Plata).
  - $100 MXN: Mesa VIP Supporter 👑 (Corona Dorada VIP en perfil).
  - Enlaces oficiales directos a PayPal (`paypal.me/GameKevMXSR`), SPEI BBVA y contacto empresarial.
- **Botón de Donativo:** Acceso rápido con ícono de corazón/apoyo en la barra superior del feed.

### 3.4 Publicidad Nativa Cyber-Night (Google AdMob Mockup)
- **Tarjeta Patrocinada (`CyberAdMobCard`):** Banner nativo con efecto Glassmorphism y bordes ámbar/cian intercalado cada 6 establecimientos en el feed principal.

### 3.5 Optimización de Costos en Firestore 5.0 (Costo Cero Spark & Expansión Blaze)
Administrado por `FirestoreCostOptimizer` (`lib/core/services/firestore_cost_optimizer.dart`):
1. **Regla 1 — Cero Multimedia en Base de Datos:** Las fotos de ambiente y flyers se almacenan exclusivamente en Firebase Storage o servidores externos optimizados (WebP/JPG ligero). Firestore solo contiene URLs ligeras garantizando payloads inferiores a 2 KB por documento.
2. **Regla 2 — Cero Lecturas Fantasma en Segundo Plano:** Suscripción estricta a `WidgetsBindingObserver`. Los listeners reactivos de `snapshots()` se suspenden de inmediato cuando la app pasa a segundo plano (`paused`, `inactive`, `hidden`) y se reanudan al volver al primer plano (`resumed`).
3. **Regla 3 — Push Notifications con FCM:** Las alertas de seguridad comunitaria y promociones relámpago 2x1 se distribuyen mediante Firebase Cloud Messaging (FCM, gratuito e ilimitado) en lugar de consultas continuas o sondeo repetitivo (polling) a Firestore.
4. **Economía de Expansión Regional (Plan Blaze):** Al extender la cobertura a municipios vecinos (Comala, Coquimatlán, Manzanillo), las consultas se segmentan por corredor (`corridorId`). Por encima de la cuota mensual gratuita de 1.5M de lecturas (50k/día), el costo en Firebase es de solo ~$0.06 USD (~$1 MXN) por cada 100,000 lecturas adicionales.

---

## 4. 🏗️ Arquitectura de Carpetas (Clean Architecture + Feature-First)

```
lib/
├── core/
│   ├── theme/
│   │   ├── app_colors.dart         # Paleta Cyber-Night, gradientes y glows
│   │   ├── app_typography.dart     # Tipografías Syne, Outfit y Space Grotesk
│   │   └── app_theme.dart          # Configuración global de ThemeData Dark
│   └── widgets/
│       ├── glass_container.dart    # BackdropFilter con bordes translúcidos
│       ├── neon_badge.dart         # Píldoras dinámicas (% aforo, presencia en vivo, VIP, 2x1)
│       └── pulsing_glow.dart       # Efecto de respiración y aura neón
│
├── features/
│   ├── auth/
│   │   ├── domain/models/user_model.dart     # Modelo de usuario (Invitado, Social, Supporter)
│   │   └── presentation/
│   │       ├── providers/auth_provider.dart  # StateNotifier de sesión social y estatus supporter
│   │       └── widgets/auth_modal.dart       # Modal Glassmorphism de acceso y perfil
│   ├── checkin/
│   │   ├── domain/models/check_in_record.dart # Modelo de check-in con TTL de 2 horas y JSON serializable
│   │   └── presentation/
│   │       ├── providers/check_in_provider.dart # Riverpod StateNotifier con geocerca 40m y medallas
│   │       └── widgets/
│   │           ├── venue_check_in_button.dart   # Botón Cyber-Night "¡Ya llegué! (Check-in 40m)"
│   │           └── check_in_celebration_dialog.dart # Modal Glassmorphism con entrega de medalla
│   ├── monetization/
│   │   └── presentation/widgets/
│   │       ├── patreon_support_modal.dart    # Modal de apoyo comunitario Patreon ($25, $50, $100 MXN)
│   │       └── cyber_admob_card.dart         # Tarjeta publicitaria nativa Glassmorphism cada 6 locales
│   └── venues/
│       ├── domain/models/venue_model.dart    # Entidad de bar con telemetría de presencia y metadata
│       └── presentation/
│           ├── providers/venue_providers.dart # Riverpod (22 locales conurbados, aforo reactivo)
│           ├── widgets/
│           │   ├── filter_chips_bar.dart
│           │   ├── hot_right_now_card.dart   # Tarjeta Hero con aforo + telemetría en vivo
│           │   ├── venue_card.dart           # Tarjeta con insignia 👥 X en vivo
│           │   ├── venue_detail_bottom_sheet.dart # Detalle con telemetría en radio de 40m
│           │   └── faded_red_report_button.dart
│           └── views/
│               ├── discovery_feed_view.dart  # Feed con perfil, apoyo Patreon y ads intercalados
│               └── venue_detail_map_view.dart
│
└── main.dart                       # Entrypoint con ProviderScope y orientación fija
```

---

## 5. 🎛️ Orquestación y Centro de Control Maestro Multi-Chat
Para coordinar el desarrollo entre múltiples chats simultáneos en Antigravity:
- **Motor de Barrido Automatizado (`tool/master_sweep.dart`):** Escanea los cerebros de Antigravity (`~/.gemini/antigravity/brain`), estado de Git, dependencias y ejecuta la suite de pruebas.
- **Registro Maestro Persistente (`docs/MASTER_CONTROL_REGISTER.md`):** Bitácora versionada en el repositorio que sincroniza el estado de cada chat, módulo y pruebas.
- **Protocolo de Comandos Rápidos (`tool/master_control_protocol.md`):** Permite disparar la unificación con comandos como `"actualizar todo"`, soportando modalidad rápida o profunda (`--deep`).
