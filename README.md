# RendiApp — Rendición de Caja Chica

Aplicación móvil desarrollada en **Flutter** (100% offline-first) para registrar gastos de caja chica con fotografías de boletas de respaldo y exportar informes mensuales listos para entregar.

## Funcionalidades principales

- **Configuración inicial de Responsable y Empresas:** Registra tu nombre una sola vez y administra tus empresas (ej. *Mantenciones del Sur*, *Empresa de Seguridad*) con selección mediante menú desplegable.
- **Gestión de ciclos de rendición:** Rango de fechas (`Desde` – `Hasta`), monto entregado de caja chica, cálculo en tiempo real de total gastado y saldo disponible.
- **Captura de boletas:** Fotografía desde cámara o galería con recorte manual en móvil y compresión automática local para mantener los informes livianos.
- **Exportación lista para entregar:**
  - **Excel (`.xlsx`):** Encabezado con responsable, empresa, fechas y monto entregado; tabla de 3 columnas (`Fecha`, `Detalle / Descripción`, `Monto`) y fórmulas reales de Excel (`=SUM(...)`) para total gastado y saldo.
  - **Word (`.docx`) o PDF (`.pdf`):** Documento de respaldo a elección del usuario con `Fecha`, `Descripción`, `Monto` (opcional) e imagen de la boleta con salto de página automático hacia la siguiente.

## Estructura del proyecto

```text
lib/
  main.dart
  src/
    app.dart
    core/
      formatters.dart
      image_storage_service.dart
    data/
      database/app_database.dart
      models/
        empresa.dart
        rendicion.dart
        gasto.dart
    providers/
      app_providers.dart
    services/
      export/
        excel_exporter.dart
        pdf_exporter.dart
        word_exporter.dart
        report_export_service.dart
    ui/
      screens/
        onboarding_screen.dart
        home_screen.dart
        nueva_rendicion_sheet.dart
        rendicion_detail_screen.dart
        gasto_form_screen.dart
        export_sheet.dart
        empresas_profile_screen.dart
```

## Cómo ejecutar

```bash
flutter pub get
flutter run
```
