# altiro

**Red de pedidos en ruta, reserva de capacidad mixta y pagos anticipados para restaurantes independientes.**

`altiro` reduce el tiempo perdido durante la colación y horarios de alta demanda coordinando selección anticipada de menú, reserva con hora de llegada, pago previo validado en servidor y priorización en cocina. El consumo presencial (*dine-in*) es prioritario y el retiro en local (*pick-up*) es complementario; no incluye delivery ni sustituye el servicio convencional del restaurante.

---

## Ecosistema de aplicaciones

El proyecto opera como un monorepo con **tres aplicativos Flutter/Dart independientes** y un **backend compartido en Cloud Functions (Node.js + TypeScript)** sobre Firebase / Google Cloud:

1. **`altiro` (`apps/altiro`) — Aplicación para comensales**
   - Acceso y registro con Firebase Authentication, recuperación de contraseña y perfil persistente (`users/{uid}`) con consentimientos separados de ubicación y promociones.
   - Descubrimiento por cercanía y búsqueda en vivo por restaurante o plato, vista de lista y mapa cercano.
   - Carta digital en CLP, pedidos individuales y grupales (1 a 8 personas con asignación y observaciones por comensal), reserva con fecha/hora de llegada y modalidad presencial o retiro.
   - Seguimiento en tiempo real en *Mis pedidos* (activos e historial), solicitud de cancelación conforme a reglas de servicio y reseñas verificadas.

2. **`altiro Partners` (`apps/partners`) — Portal web y móvil para restaurantes**
   - Registro empresarial con alta de local y asignación automática de rol `admin` (y opcionalmente `kitchen`) en `restaurants/{rid}/members/{uid}`.
   - Layout adaptable web/móvil con 7 módulos operativos: **Resumen y conciliación** (comisión 6% base y cargo PSP referencial separados), **Reservas y pedidos** (check-in de llegada, aviso +15 min, cierre por inasistencia desde +20 min y entrega), **Carta e inventario**, **Capacidad y mesas (operación mixta)**, **Equipo y cocina** (alta de cuentas individuales `kitchen` para KDS sin cerrar la sesión del administrador), **Reseñas** y **altiro Premium** (`$40.000 + IVA = $47.600/mes`, sin activación desde cliente).

3. **`altiro KDS` (`apps/kds`) — Pantalla operativa de cocina (Kitchen Display System)**
   - Acceso individual exclusivo para personal con rol `kitchen` activo en el restaurante.
   - Lectura en tiempo real sobre la proyección mínima `kds_tickets` (únicamente comandas pagadas, sin montos financieros ni datos de contacto del comensal), ordenadas por hora de inicio objetivo (`llegada − tiempo de preparación − margen inicial`).
   - Transiciones lineales sincronizadas con servidor (`Por preparar` → `En preparación` → `Listo para servir` → `Entregado`), indicador de conexión y botón manual **Actualizar** contra servidor (`Source.server`).

4. **Backend transaccional (`functions/`) y Hub web (`hosting/hub/`)**
   - Lógica de negocio crítica en Cloud Functions v2 (`southamerica-west1`) con transacciones atómicas en Firestore.
   - Portada web unificada en Firebase Hosting con acceso a `/altiro/`, `/partners/` y `/kds/`.

---

## Estructura del monorepo

```text
altiro/
├── apps/
│   ├── altiro/                # App Flutter para comensales (Web / Android)
│   ├── partners/              # App Flutter web/móvil para administración de locales
│   └── kds/                   # App Flutter operativa de cocina (Tablet / Web)
├── functions/                 # Backend Cloud Functions v2 (Node.js + TypeScript)
│   ├── src/
│   │   ├── auth/              # Validación de identidad y roles (uid / admin / kitchen)
│   │   ├── services/          # Motor de capacidad, órdenes, Webpay, operaciones y Premium
│   │   ├── store/             # Abstracción transaccional (Firestore Admin / memoria tests)
│   │   └── index.ts           # Exportación de Cloud Functions callable y programadas
│   └── test/                  # Suite de pruebas de aceptación del backend (node:test)
├── hosting/
│   └── hub/                   # Portada web unificada (enlaces a /altiro, /partners, /kds)
├── scripts/
│   └── build_web_all.ps1      # Compilación web multi-app y empaquetado a hosting/dist
├── firebase.json              # Configuración de Firestore, Functions, Hosting y Emulators
├── .firebaserc                # Alias de proyecto Firebase (altiro-staging)
├── firestore.rules            # Reglas endurecidas de seguridad y aislamiento multi-tenant
└── firestore.indexes.json     # Índices compuestos para orders, kds_tickets y capacity_slots
```

---

## Arquitectura técnica

- **Presentación:** Flutter / Dart (`material_ui`, tipografía `Nunito` vía `google_fonts`), diseño modular desacoplado mediante interfaces de repositorio (`RestaurantsRepository`, `OrdersRepository`, `ProfileRepository`, `KdsRepository`, `PartnersRepository`) con implementaciones sobre Cloud Firestore / Cloud Functions para staging y en memoria para pruebas de widgets.
- **Identidad y aislamiento multi-tenant:** Firebase Authentication compartido con membresías por restaurante en `restaurants/{rid}/members/{uid}`. Las reglas endurecidas en `firestore.rules` aplican denegación por defecto:
  - Comensal (`uid`): lectura/escritura solo de su propio perfil (`users/{uid}`) y lectura de sus pedidos (`orders/{oid}`).
  - Administrador (`isAdmin(rid)`): lectura de pedidos, capacidad y suscripción solo de sus locales autorizados; gestión de carta, pausa, capacidad y equipo.
  - Cocina (`isKitchen(rid)`): lectura exclusiva de `kds_tickets` de su restaurante (sin acceso al documento financiero `orders`).
  - Mutaciones críticas (`orders`, `kds_tickets`, `payments`, `subscriptions`, `capacity_slots`, `refunds`, `audit_events`): escritura bloqueada en cliente (`allow write: if false`) y reservada exclusivamente al backend con Admin SDK.
- **Motor determinista de capacidad mixta (`createOrderHold`):** transacción atómica en Firestore que valida horarios, pausa del local, stock de productos, cupo de mesas protegidas frente a la carga presencial convencional (en modalidad retiro solo consume cocina y stock) y crea un *hold* temporal de 10 minutos calculando el inicio objetivo. Si no hay cupo, retorna horarios alternativos sin sobreventa.
- **Pagos e integridad (`initWebpayPayment` / `confirmWebpayPayment` / `expireStaleHolds`):** integración con **Webpay Plus Integración (Transbank REST v1.2)** ejecutada **fuera** de las transacciones de Firestore, leyendo credenciales desde variables de entorno / Google Secret Manager. Garantiza idempotencia, conciliación ante pagos inciertos o rechazados, liberación de cupos vencidos y la regla invariable de que **sin pago autorizado por servidor jamás se crea una comanda en `kds_tickets`**.
- **Reglas de servicio y Premium:** `cancelOrderCustomer` (cancelación gratuita hasta 15 min antes de llegada y sin inicio en cocina; fuera de ventana pasa a revisión), `advanceKdsTicketStatus` (control de concurrencia por `version`), `registerArrivalAndDelivery` (check-in, aviso +15 min, cierre por inasistencia permitido solo desde +20 min con motivo auditable), `managePremiumSubscription` (`$40.000 + IVA = $47.600` validado por servidor) y `validateCoupon`.

---

## Estado de pruebas automatizadas

Todos los módulos cuentan con análisis estático limpio y pruebas automatizadas aprobadas:

| Módulo | Análisis / Build | Pruebas automatizadas | Cobertura destacada |
|---|---|---|---|
| **`functions/`** | `npm run build` (`tsc`): **0 errores** | `npm test`: **5 / 5 aprobadas** | Concurrencia último cupo sin sobreventa (`TC-07/17`), pago aprobado/rechazado/incierto + idempotencia + `expireStaleHolds` (`TC-02/03/21`), aislamiento rol/local (`TC-09/11`), cancelación/carrera KDS/atraso/no-show (`TC-18/19/20`), Premium `$47.600` y cupones (`TC-13/16`). |
| **`apps/altiro`** | `flutter analyze`: **0 problemas** | `flutter test`: **5 / 5 aprobadas** | Acceso/registro con validaciones inline, descubrimiento/filtros/mapa, flujo E2E carta → carrito → checkout → confirmación → *Mis pedidos*, edición/cierre de sesión en *Mi perfil* y manejo de error Firebase. |
| **`apps/partners`** | `flutter analyze`: **0 problemas** | `flutter test`: **2 / 2 aprobadas** | Registro empresarial con alta de local, pausa de pedidos, alta de productos CLP, check-in de reserva y creación de cuenta individual de cocina (`kitchen`) sin cerrar la sesión del admin. |
| **`apps/kds`** | `flutter analyze`: **0 problemas** | `flutter test`: **2 / 2 aprobadas** | Acceso individual de cocina, desglose por persona con observaciones, ciclo completo `Por preparar → En preparación → Listo → Entregado`, retiro de cola activa y refresco manual. |

---

## Guía rápida de ejecución local y despliegue

> **Seguridad y archivos excluidos:** Por diseño de seguridad (`.gitignore`), los archivos de configuración por ambiente (`firebase_options.dart`, `google-services.json`, `.env`) y las credenciales de Webpay Plus **no se versionan en Git**. Cada desarrollador genera `firebase_options.dart` localmente con `flutterfire configure --project=altiro-staging` y gestiona los secretos del PSP mediante Google Secret Manager.

### 1. Requisitos previos
- Flutter SDK (canal estable, Dart 3.14+)
- Node.js 22+ y npm
- Firebase CLI (`npm install -g firebase-tools`)
- Java JDK 21+ (requerido únicamente para correr **Firebase Emulator Suite** localmente)

### 2. Ejecutar pruebas de los 4 módulos
```powershell
# Backend Cloud Functions
cd functions; npm install; npm run build; npm test

# Aplicaciones Flutter
cd ..\apps\altiro;   flutter pub get; flutter analyze; flutter test
cd ..\partners;      flutter pub get; flutter analyze; flutter test
cd ..\kds;           flutter pub get; flutter analyze; flutter test
```

### 3. Probar todo el ecosistema localmente (Firebase Emulators + Chrome)
En la primera terminal (raíz del repositorio):
```powershell
cd functions; npm run build
cd ..
firebase emulators:start --only auth,firestore,functions,hosting --project altiro-staging
```

En terminales separadas, levantar las 3 aplicaciones apuntando a los emuladores (`--dart-define=USE_EMULATORS=true`):
```powershell
cd apps\altiro;   flutter run -d chrome --web-port 8085 --dart-define=USE_EMULATORS=true
cd apps\kds;      flutter run -d chrome --web-port 8086 --dart-define=USE_EMULATORS=true
cd apps\partners; flutter run -d chrome --web-port 8087 --dart-define=USE_EMULATORS=true
```

### 4. Desplegar a `altiro-staging`
1. Registrar secretos de Webpay Plus Integración en Secret Manager (una sola vez):
   ```powershell
   firebase functions:secrets:set WEBPAY_COMMERCE_CODE --project altiro-staging
   firebase functions:secrets:set WEBPAY_API_KEY --project altiro-staging
   ```
2. Desplegar reglas, índices y Cloud Functions:
   ```powershell
   firebase deploy --only firestore:rules,firestore:indexes,functions --project altiro-staging
   ```
3. Compilar el hub web junto a las 3 aplicaciones Flutter y desplegar Firebase Hosting:
   ```powershell
   .\scripts\build_web_all.ps1
   firebase deploy --only hosting --project altiro-staging
   ```

---

## Historial de desarrollo

Este repositorio consolida **tres meses de desarrollo iterativo en entorno local** previos a su publicación inicial en GitHub. A lo largo de ese ciclo se levantaron y refinaron los requisitos funcionales y de negocio, el prototipo de referencia visual, la arquitectura multiaplicación en Flutter/Dart, el modelo de datos y reglas de seguridad en Cloud Firestore, el backend transaccional en Cloud Functions (TypeScript) y las pruebas automatizadas que respaldan la sincronización actual del monorepo.

---

## Equipo

- **Jorge Andrés Sereño Silva** — Creador de la iniciativa y codirector (producto, negocio, arquitectura e integraciones).
- **Orlando Ezequiel Josué Rodríguez López** — Codirector e ingeniería de software (experiencia de usuario, desarrollo y validación).
