# 📦 Inventia — Sistema de Gestión de Inventario

Aplicación móvil Android para la gestión de inventario, control de stock, alertas, escaneo QR y balance financiero para pequeñas empresas, respaldada por una API REST en Spring Boot y base de datos PostgreSQL 18.

---

## 🛠️ Requisitos Previos (Qué instalar)

Para ejecutar el proyecto completo en un entorno local necesitas:

1. **Java Development Kit (JDK) 25:** Necesario para compilar y ejecutar el backend en Spring Boot.
2. **PostgreSQL 18:** Gestor de base de datos relacional, puerto 5434 (incluye **pgAdmin 4** para administrar el esquema).
3. **Maven 3.9+:** *(Opcional si usas el wrapper `./mvnw` o `./mvnw.cmd` incluido en `backend/`)*.
4. **Android Studio (Ladybug o superior):**Version de Android: Android 17.0, API Level 37.2 .Con el SDK de Android configurado (API 24+ mínimo recomendado) y un emulador o dispositivo físico Android.
5. **Git:** Para clonar y versionar el repositorio.

---

## 🚀 Guía de Instalación y Puesta en Marcha

### 1. Clonar el repositorio
```bash
git clone [https://github.com/realgy99/Inventia-repositorio.git](https://github.com/realgy99/Inventia-repositorio.git)
cd Inventia-repositorio

## Configuración clave: contraseña de pgAdmin y móvil por USB

* **Contraseña de pgAdmin en el backend:** Abre el archivo de configuración del backend (`src/main/resources/application.properties`) y coloca en la propiedad de contraseña de la base de datos (`spring.datasource.password`) la misma contraseña que usas en **pgAdmin** para el usuario de PostgreSQL (por ejemplo, `postgres`). Si no coincide, Spring Boot fallará al abrir la conexión JDBC.
* **Probar con móvil Android conectado por USB:** Conecta el teléfono por cable USB con la **depuración USB** activada, ejecuta en CMD:
  ```cmd
  "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -d reverse tcp:8080 tcp:8080
