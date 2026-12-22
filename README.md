<div align="center">
  <img src="assets/icon/app_icon.png" alt="Logo de RendiApp" width="104" />
  <h1>RendiApp</h1>
  <p>Gestión de rendiciones de caja chica</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white" alt="Flutter y Dart" />
    <img src="https://img.shields.io/badge/Datos-SQLite-0F766E?logo=sqlite&logoColor=white" alt="SQLite" />
    <img src="https://img.shields.io/badge/Idioma-Espa%C3%B1ol-475569" alt="Español" />
  </p>
</div>

RendiApp permite registrar gastos de caja chica, adjuntar boletas y generar informes para entregar una rendición. Está desarrollada en Flutter y almacena los datos localmente para trabajar sin conexión a internet.

## Funcionalidades

- **Perfil y empresas** · Configura el nombre del responsable y administra las empresas asociadas a las rendiciones.
- **Rendiciones** · Define un período y un monto asignado. Consulta el total gastado y el saldo disponible.
- **Gastos y boletas** · Registra fecha, descripción y monto. Adjunta imágenes desde la cámara o la galería, con recorte y compresión local.
- **Firma** · Guarda una firma para incorporarla a la rendición al cerrarla.
- **Exportación** · Genera una planilla Excel y el respaldo de boletas en PDF, Word o ambos. Comparte los archivos desde la aplicación.

## Formatos de salida

| Formato | Contenido |
| --- | --- |
| Excel (`.xlsx`) | Datos de la rendición, detalle de gastos, fórmulas de total y saldo, y firma cuando está disponible. |
| PDF (`.pdf`) | Respaldo de boletas con sus datos e imágenes. |
| Word (`.docx`) | Respaldo editable de boletas con sus datos e imágenes. |

La planilla Excel se genera junto con el formato de respaldo seleccionado.

## Cómo usarla

1. Configura el responsable y registra una empresa.
2. Crea una rendición con sus fechas y monto asignado.
3. Agrega los gastos y las fotografías de las boletas.
4. Revisa el saldo y cierra la rendición con la firma correspondiente.
5. Selecciona **Exportar informe** para generar y compartir los archivos.

## Desarrollo

### Requisitos

- Flutter y Dart compatibles con la versión indicada en [`pubspec.yaml`](pubspec.yaml).
- Un dispositivo o emulador configurado para la plataforma de destino.
- Para iOS, macOS y Xcode.

### Instalación

Desde la raíz del proyecto, instala las dependencias y ejecuta la aplicación.

```bash
flutter pub get
flutter run
```

Para consultar los dispositivos disponibles o seleccionar uno en particular, utiliza `flutter devices` y `flutter run -d <id>`.

### Análisis y pruebas

```bash
flutter analyze
flutter test
```

## Estructura del proyecto

```text
lib/
├── main.dart                 # Punto de entrada
└── src/
    ├── app.dart              # Aplicación y tema
    ├── core/                 # Formatos y almacenamiento de imágenes
    ├── data/                 # Base de datos SQLite y modelos
    ├── providers/            # Estado y dependencias con Riverpod
    ├── services/export/      # Generación de Excel, PDF y Word
    └── ui/                   # Pantallas y componentes
assets/                       # Recursos gráficos
test/                         # Pruebas automatizadas
```

## Tecnologías

| Área | Tecnología |
| --- | --- |
| Interfaz | Flutter y Material 3 |
| Estado | Riverpod |
| Persistencia | SQLite mediante `sqflite` |
| Imágenes | `image_picker`, `image_cropper` e `image` |
| Exportación | `excel`, `pdf` y `archive` |
| Compartir | `share_plus` |

## Datos locales

La base de datos, las imágenes y los informes se guardan en el almacenamiento de la aplicación. Los datos pueden perderse al desinstalarla. Conserva una copia de los informes que necesites archivar.
