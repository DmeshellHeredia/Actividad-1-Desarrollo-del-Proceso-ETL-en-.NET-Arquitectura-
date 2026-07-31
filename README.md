# Proceso ETL en .NET 8 — Worker Service

Worker Service en **.NET 8** que implementa un proceso **ETL** para un sistema de análisis
de ventas. Esta entrega (Actividad 1) se centra en el **proceso de extracción (E)**: la
lectura de datos desde tres tipos de fuente y su carga en tablas de **staging**, con
registro de eventos mediante `ILogger`. El mismo worker implementa además las fases de
transformación y carga del pipeline.

> Los diagramas de arquitectura y la documentación técnica se entregan por separado.

---

## Fuentes de datos (extracción)

| Fuente | Tecnología | Componente | Interfaz |
|---|---|---|---|
| **Archivos CSV** | CsvHelper | `Servicios/LectorCsv.cs` | `ILectorFuente` |
| **Base de datos relacional** (`ventas_oltp`) | ADO.NET (`MySqlConnection`) | `Oltp/LectorOltp.cs` | `ILectorOltp` |
| **API REST** (`src/ApiVentas`) | `HttpClient` + `IHttpClientFactory` | `Api/ServicioApiVentas.cs` | `IServicioApiVentas` |
| **Base de datos externa** (`ventas_externa`) | ADO.NET | `BaseDatosExterna/ServicioBaseExterna.cs` | `IServicioBaseExterna` |

Los datos extraídos se cargan en tablas **staging** mediante `Servicios/CargadorStaging.cs`.
La orquestación está en `TrabajadorEtl.cs` (`BackgroundService`), que registra eventos y
errores con `ILogger` y mide tiempos con `Stopwatch`.

---

## Atributos de calidad

- **Rendimiento** — extracción `async/await`, inserción por lotes en staging, métricas con `Stopwatch`.
- **Escalabilidad** — fuentes modulares activables por configuración (`ConfiguracionFuentesAdicionales`); agregar una fuente nueva es implementar su interfaz y registrarla en DI.
- **Seguridad** — las credenciales van en `appsettings.json` (**excluido de git**); se versiona solo `appsettings.example.json` como plantilla.
- **Mantenibilidad** — separación por capas, inversión de dependencias (`Program.cs`) e interfaces por fuente (principios SOLID).

---

## Estructura

```
src/
  EtlServicio/          Worker Service .NET 8 (ETL: extracción + transformación + carga)
    Servicios/LectorCsv.cs           Extracción CSV (CsvHelper)
    Oltp/LectorOltp.cs               Extracción BD relacional (ADO.NET)
    Api/ServicioApiVentas.cs         Extracción API REST (HttpClient)
    BaseDatosExterna/                Extracción BD externa
    Servicios/CargadorStaging.cs     Carga a tablas staging
    TrabajadorEtl.cs                 Orquestación (BackgroundService, ILogger)
    Configuracion/                   Configuración centralizada (JSON)
  ApiVentas/            API REST local que actúa como fuente adicional
datos/crudos/           Archivos CSV de origen
sql/mysql/              Scripts para crear las bases de datos y tablas
tests/                  Pruebas unitarias e integración del ETL
```

---

## Cómo ejecutar

**Requisitos:** .NET 8 SDK y MySQL 8.

1. **Crear las bases de datos** (como `root` en MySQL), en orden:
   ```
   01_crear_schema.sql                   esquemas y usuario ETL
   02_crear_tablas_staging.sql           tablas de aterrizaje (destino de la extracción)
   03_crear_tablas_analiticas.sql        esquema analítico (destino de la carga)
   06_base_externa.sql                   fuente: BD externa
   08_crear_base_transaccional_oltp.sql  fuente: BD relacional (OLTP)
   ```

2. **Configurar credenciales:** copiar `src/EtlServicio/appsettings.example.json` →
   `src/EtlServicio/appsettings.json` y completar las cadenas de conexión.

3. **Levantar la API REST** (fuente adicional), en otra terminal:
   ```bash
   dotnet run --project src/ApiVentas   # queda en http://localhost:5100
   ```

4. **Ejecutar el Worker:**
   ```bash
   dotnet run --project src/EtlServicio
   ```

5. **Pruebas:**
   ```bash
   dotnet test
   ```

---

## Notas

- Motor de datos: **MySQL** con **ADO.NET** (no se usa EF Core).
- Las credenciales nunca se versionan: `.gitignore` excluye `appsettings.json`.
