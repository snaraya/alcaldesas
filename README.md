# Bases municipales de Chile, 2004–2024

Construcción de bases sobre candidaturas y alcaldesas en 345 comunas, para las elecciones de 2004, 2008, 2012, 2016, 2021 y 2024.

| Base | Unidad de observación | Script |
|------------------------|------------------------|------------------------|
| `B1_candidaturas` | Persona candidata × cargo × elección | `02-B1.R` |
| `B2_panel_comunas` | Comuna × elección | `04-B2.R` |
| `B2_panel_comunas_contexto` | Panel B2 con datos del alcalde electo y contexto | `05-contexto_sinim_censo.R` |

La definición de cada variable está en la hoja `Diccionario` de `Plantilla_base_alcaldesas.xlsx`.

## Requisitos

- R con `dplyr` 1.2.0 o superior (se usan `recode_values()` y `replace_values()`).
- Conexión a internet para descargar datos de SINIM (script 05).

``` r
install.packages(c("tidyverse", "readxl", "writexl", "haven", "labelled",
                   "janitor", "stringi", "sjmisc", "arrow", "pak"))
pak::pak("robsalasco/sinimr")
pak::pak("snaraya/votosCL")
```

## Estructura de carpetas

``` text
carpeta_superior/
├── Plantilla_base_alcaldesas.xlsx
└── proyecto/                     <- directorio de trabajo
    ├── 00-municipales_2004_2024.R
    ├── 01-municipales_1992_2000.R
    ├── 02-B1.R
    ├── 03-participacion.R
    ├── 04-B2.R
    ├── 05-contexto_sinim_censo.R
    ├── input/
    │   ├── resultados_municipales_1992_2000.xlsx
    │   ├── trayectoria_candidato.xlsx
    │   ├── codigos_comunales.rda
    │   ├── participacion/
    │   │   ├── 2012_10_Alcaldes_DatosEleccion.xlsx
    │   │   ├── 2016_10_Alcaldes_DatosEleccion.xlsx
    │   │   ├── 2021_05_Alcaldes_Datos_Eleccion.xlsx
    │   │   └── 2024_10_Alcaldes_Datos_Eleccion.xlsx
    │   └── contexto/
    │       └── personas_censo2024.parquet
    └── data/                     <- salidas finales
```

Las carpetas `input/` y `data/` deben existir antes de ejecutar los scripts.

## Ejecución

Abrir el proyecto de R (`.Rproj`) o fijar la carpeta del proyecto como directorio de trabajo, y ejecutar en este orden:

``` r
source("00-municipales_2004_2024.R")
source("01-municipales_1992_2000.R")
source("02-B1.R")
source("03-participacion.R")
source("04-B2.R")
source("05-contexto_sinim_censo.R")
```

Los scripts 03, 04 y 05 comienzan con `rm(list = ls())`: borran los objetos del entorno.

| Script | Qué hace | Principales salidas |
|-----------|-------------------------------|-----------------------------|
| 00 | Prepara candidatos y electos 2004–2024 desde `votosCL` | `input/*.rds` de alcaldes y concejales |
| 01 | Prepara resultados 1992–2000 y alcaldesas electas | `input/mujeres_municipales_1992_2000.rds`, `input/municipales_2000.rds` |
| 02 | Construye B1 | `data/B1_candidaturas` (`.rds`, `.xlsx`, `.dta`, `.sav`) |
| 03 | Calcula la participación electoral | `input/participacion.rds` |
| 04 | Construye el panel comunal | `data/B2_panel_comunas.rds` |
| 05 | Agrega datos de SINIM y Censo | `data/B2_panel_comunas_contexto` (`.rds`, `.xlsx`, `.dta`, `.sav`) |
| 99 | Revisión de duplicados de `id_persona` | `input/correcciones.xlsx` |

Después de modificar un script, volver a ejecutar los que dependen de sus salidas.

## Criterios de uso

- Las variables `_lag` corresponden a la elección anterior.
- Las variables `_c2024` provienen del Censo 2024, aunque el diccionario pide el Censo 2002. Son posteriores a las elecciones: no interpretarlas como línea base.
- `pct_voto_derecha_lag`, `pct_voto_izquierda_lag` y `pct_voto_indep_lag` se clasifican por pacto, no por partido. No siempre suman 100%.
- `voto_obligatorio` vale 1 solo en 2024, según el diccionario. No refleja el voto obligatorio de 2004 y 2008.
- `pacto` contiene la letra o código de la lista, no el nombre del pacto.

## Alcaldesas por reemplazo (lista parcial)

Se registran en la fila de la elección siguiente (t-1).

| Comuna   | Asunción | Persona       | Fila del panel |
|----------|----------|---------------|----------------|
| Til Til  | 2020     | Eva Aburto    | 2021           |
| Dalcahue | 2021     | Susana Vera   | 2024           |
| El Monte | 2022     | Zandra Maulén | 2024           |

La base de datos está en continua actualización.
