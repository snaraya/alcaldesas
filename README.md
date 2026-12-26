# Bases municipales de Chile, 2004–2024

Candidaturas y alcaldesas en 345 comunas, elecciones de 2004, 2008, 2012, 2016, 2021 y 2024.

| Base | Unidad | Dimensión | Llave | Script |
|---|---|---|---|---|
| `B1_candidaturas` | Persona candidata × cargo × elección | 74.240 × 19 | `cut`, `anio`, `cargo`, `id_persona` | 02 |
| `B2_panel_comunas` | Comuna × elección | 2.070 × 33 | `cut`, `anio` | 04 |
| `B2_panel_comunas_contexto` | Comuna × elección | 2.070 × 59 | `cut`, `anio` | 05 |

La construcción detallada, con código, está en `Libro_de_codigos.docx`.

## Requisitos

- R con `dplyr` 1.2.0 o superior (`recode_values()`, `replace_values()`).
- Internet para SINIM (script 05).

```r
install.packages(c("tidyverse", "readxl", "writexl", "haven", "labelled",
                   "janitor", "stringi", "sjmisc", "arrow", "pak"))
pak::pak("robsalasco/sinimr")
pak::pak("snaraya/votosCL")
```

## Archivos de entrada

Las rutas son relativas a la carpeta del proyecto. `../` indica la carpeta superior.

| Archivo | Lo usa |
|---|---|
| input/resultados_municipales_1992_2000.xlsx | 01 |
| input/trayectoria_candidato.xlsx | 01 |
| input/codigos_comunales.rda | 01 |
| input/candidatos_dup.xlsx (correcciones manuales) | 02 |
| input/participacion/2012_10_Alcaldes_DatosEleccion.xlsx | 03 |
| input/participacion/2016_10_Alcaldes_DatosEleccion.xlsx | 03 |
| input/participacion/2021_05_Alcaldes_Datos_Eleccion.xlsx | 03 |
| input/participacion/2024_10_Alcaldes_Datos_Eleccion.xlsx | 03 |
| input/contexto/personas_censo2024.parquet | 05 |

Las carpetas `input/` y `data/` deben existir.

## Ejecución

```r
source("00-municipales_2004_2024.R")
source("01-municipales_1992_2000.R")
source("02-B1.R")
source("03-participacion.R")
source("04-B2.R")
source("05-contexto_sinim_censo.R")
```

Los scripts 03, 04 y 05 borran el entorno con `rm(list = ls())`.

| Script | Entradas principales | Salidas |
|---|---|---|
| 00 | votosCL | input/: candidatos, electos y totales (.rds) |
| 01 | Resultados 1992–2000, trayectoria, códigos | input/mujeres_municipales_1992_2000, input/municipales_2000 |
| 02 | Salidas de 00 y 01, candidatos_dup | data/B1_candidaturas (.rds, .xlsx, .dta, .sav) |
| 03 | Planillas de participación | input/participacion.rds |
| 04 | B1 y salidas de 00, 01 y 03 | data/B2_panel_comunas.rds (33 variables) |
| 05 | B2, B1, SINIM, Censo, base externa | data/B2_panel_comunas_contexto (.rds, .xlsx, .dta, .sav) |

### Correcciones manuales (`99-revisiones.R`)

`99-revisiones.R` no forma parte de la secuencia. Lee B1 y lista los identificadores que aparecen con ambos sexos; con él se descargó `input/candidatos_dup.xlsx` (la línea de exportación está hoy comentada) y luego se corrigió a mano. Ese archivo corregido es un insumo de `02`: debe conservarse, porque volver a exportarlo no recupera las correcciones.

## Criterios de uso

- Las variables `_lag` corresponden a la elección anterior.
- `NA` es sin dato o sin verificar: no reemplazar por 0.
- `pacto` es el código de la lista, no el nombre del pacto.

### Clasificación de pactos (voto a alcalde)

| Año | Izquierda | Derecha |
|---|---|---|
| 2004 | A, C | B |
| 2008 | C, D, F | E |
| 2012 | A, C, E, F, G | H |
| 2016 | C, E, K, M, O, P, R | F, I |
| 2021 | K, M, XS, XU, XY, XZ, ZB | XE, XO, XX, YC |
| 2024 | B, H, K | F, Y, Z |

## Comprobaciones

| Comprobación | Resultado en las bases revisadas |
|---|---|
| B1: filas y variables | 74.240 y 19 |
| Panel B2: filas y variables | 2.070 y 33 |
| B2 con contexto: filas y variables | 2.070 y 59 |
| Duplicados de cut + anio en B2 | 0 |
| Identificadores con ambos sexos en B1 | 0 |
| Columnas del panel iguales en la base con contexto | Sí |

## Limitaciones

- pct_mujeres_educ_sup_c2002 supera 1 en 3 filas (Río Verde y Torres del Paine). Revisar.
- Las variables rotuladas c2002 cambian entre años. pct_rural_c2002 (SINIM, basada en proyecciones del Censo 2002) varía en la mayoría de las comunas, con saltos grandes entre 2012 y 2021: confirmar la fuente de cada año. Está vacía en 2016.
- Las variables _c2024 son posteriores a las elecciones; no tratarlas como línea base.
- voto_obligatorio vale 1 solo en 2024, según la planilla; no refleja el voto obligatorio de 2004 y 2008.
- alcaldesa_por_reemplazo es parcial: 3 filas con 1 y el resto NA (sin verificar).
- participacion_lag existe desde 2016 y tiene 9 faltantes adicionales.
- n_alcaldesas_previas cuenta períodos con alcaldesas, no personas distintas.
- Confirmar la unidad de gasto_municipal_pc y que pobreza estuviera publicada antes de cada elección.

## Diccionario: B1_candidaturas

### Identificación

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `cut` | numérica | Código Único Territorial de la comuna | 00, 02 |
| `comuna` | texto | Nombre de la comuna | 00, 02 |
| `region` | texto | Región de la comuna | 00, 02 |
| `anio` | numérica | Año de la elección | 00, 02 |
| `cargo` | texto | Cargo al que se postula | 02 |
| `id_persona` | numérica | Identificador de la persona | 00, 02 |

### Persona y candidatura

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `nombre` | texto | Nombre de la persona candidata | 00, 02 |
| `sexo` | texto | Sexo: M mujer, H hombre | 00, 02 |
| `sexo_fuente` | texto | Fuente del sexo | 02 |
| `partido` | texto | Partido o condición de independiente | 00, 02 |
| `pacto` | texto | Letra o código de la lista | 00, 02 |
| `independiente` | 0/1 | 1 si es independiente | 02 |
| `indep_fuera_pacto` | 0/1 | 1 si es independiente fuera de pacto | 02 |

### Resultados

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `votos` | numérica | Votos obtenidos | 00, 02 |
| `pct_votos` | numérica | Proporción de votos válidos | 00, 02 |
| `electo` | 0/1 | 1 si resultó electo/a | 02 |

### Trayectoria

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `incumbente` | 0/1 | 1 si fue electo/a para el mismo cargo y comuna en la elección anterior | 02 |
| `concejal_previo` | 0/1 | 1 si fue concejal/a electo/a en la elección anterior | 02 |
| `fue_alcaldesa_1992_2000` | 0/1 | 1 si fue alcaldesa entre 1992 y 2000 | 01, 02 |

## Diccionario: B2_panel_comunas_contexto

Las variables marcadas en el libro de códigos como parte del panel también están en `B2_panel_comunas`.

### Identificación

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `cut` | numérica | Código Único Territorial | 02, 04 |
| `comuna` | texto | Nombre de la comuna | 02, 04 |
| `region` | texto | Región | 02, 04 |
| `anio` | numérica | Año de la elección | 02, 04 |
| `ciclo` | numérica | Número de elección: 1 (2004) a 6 (2024) | 04 |

### Alcalde o alcaldesa electa

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `id_persona` | numérica | Identificador de quien ganó la alcaldía | 05 |
| `nombre_alcalde` | texto | Nombre de quien ganó | 05 |
| `sexo_alcalde` | texto | Sexo de quien ganó: M o H | 05 |
| `partido_alcalde` | texto | Partido de quien ganó | 05 |
| `pacto_alcalde` | texto | Lista de quien ganó | 05 |
| `independiente` | 0/1 | 1 si quien ganó es independiente | 05 |
| `indep_fuera_pacto` | 0/1 | 1 si quien ganó es independiente fuera de pacto | 05 |
| `votos_alcalde` | numérica | Votos de quien ganó | 05 |
| `pct_votos_alcalde` | numérica | Proporción de votos de quien ganó | 05 |
| `concejal_previo` | 0/1 | 1 si quien ganó era concejal/a | 05 |
| `fue_alcaldesa_1992_2000` | 0/1 | 1 si la ganadora fue alcaldesa en 1992-2000 | 05 |

### Candidaturas y resultado

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `n_cand` | numérica | Candidaturas a alcalde/sa | 04 |
| `n_cand_mujeres` | numérica | Candidatas a alcaldesa | 04 |
| `pct_cand_mujeres` | numérica | Proporción de candidatas | 04 |
| `n_cand_mujeres_nuevas` | numérica | Candidatas sin contar a la alcaldesa incumbente | 04 |
| `pct_cand_mujeres_nuevas` | numérica | Proporción de candidatas nuevas | 04 |
| `alguna_candidata` | 0/1 | 1 si hubo al menos una candidata | 04 |
| `alcaldesa_electa` | 0/1 | 1 si ganó una mujer | 04 |
| `n_cand_concejalas` | numérica | Candidatas a concejala | 04 |
| `pct_cand_concejalas` | numérica | Proporción de candidatas a concejal | 04 |
| `n_concejalas_electas` | numérica | Concejalas electas | 04 |
| `unica_candidatura` | 0/1 | 1 si hubo una sola candidatura a alcalde | 04 |

### Historial de alcaldesas e incumbencia

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `alcaldesa_1992_2000` | 0/1 | 1 si la comuna tuvo alcaldesa en 1992-2000 | 04 |
| `anio_primera_alcaldesa` | numérica | Primera elección con alcaldesa; 0 si nunca | 01, 04 |
| `alcaldesa_anterior` | 0/1 | 1 si la elección anterior la ganó una mujer | 01, 04 |
| `n_alcaldesas_previas` | numérica | Alcaldesas electas acumuladas hasta t-1 | 01, 04 |
| `alcaldesa_por_reemplazo` | 0/1 | 1 si una mujer asumió por reemplazo en el período anterior | 04 |
| `incumbente_postula` | 0/1 | 1 si postula quien ganó la elección anterior | 01, 04 |
| `incumbente_mujer_postula` | 0/1 | 1 si postula la alcaldesa incumbente | 01, 04 |
| `incumbente_reelecto` | 0/1 | 1 si gana la persona incumbente | 01, 04 |
| `incumbente_mujer_reelecta` | 0/1 | 1 si gana la alcaldesa incumbente | 01, 04 |

### Reglas y variables electorales rezagadas

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `limite_reeleccion` | 0/1 | 1 desde 2021 | 04 |
| `voto_obligatorio` | 0/1 | 1 en 2024 | 04 |
| `margen_victoria_lag` | numérica | Margen entre primer y segundo lugar, elección anterior | 04 |
| `pct_voto_derecha_lag` | numérica | Voto a alcalde de derecha, elección anterior | 04 |
| `pct_voto_izquierda_lag` | numérica | Voto a alcalde de izquierda, elección anterior | 04 |
| `pct_voto_indep_lag` | numérica | Voto a independientes, elección anterior | 04 |
| `pct_nulos_blancos_lag` | numérica | Nulos y blancos, elección anterior | 00, 04 |
| `participacion_lag` | numérica | Participación en la elección anterior | 03, 04 |

### Contexto comunal

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `poblacion` | numérica | Población comunal, año t-1 | 05 |
| `pobreza` | numérica | Tasa de pobreza (proporción) | 05 |
| `dependencia_fcm` | numérica | Dependencia del Fondo Común Municipal | 05 |
| `distancia_capital_regional` | numérica | Distancia a la capital regional | 05 |
| `gasto_municipal_pc` | numérica | Gasto municipal por habitante, año t-1 | 05 |
| `pct_rural_c2024` | numérica | Proporción de población rural | 05 |
| `pct_indigena_c2024` | numérica | Proporción que se identifica como indígena | 05 |
| `pct_mujeres_educ_sup_c2024` | numérica | Mujeres 25+ con educación superior | 05 |
| `tasa_ocup_femenina_c2024` | numérica | Ocupación femenina | 05 |

### Escolaridad y serie c2002

| Variable | Tipo | Descripción | Script |
|---|---|---|---|
| `escolaridad_18mas_c2024` | numérica | Escolaridad promedio, 18 años o más (2024) | 05 |
| `pct_rural_c2002` | numérica | Proporción de población rural según SINIM | 05 |
| `pct_indigena_c2002` | numérica | Proporción indígena (serie rotulada c2002) | 05 (base externa) |
| `escolaridad_18mas_c2002` | numérica | Escolaridad promedio, 18 años o más (serie rotulada c2002) | 05 (base externa) |
| `pct_mujeres_educ_sup_c2002` | numérica | Mujeres con educación superior (serie rotulada c2002) | 05 (base externa) |
| `tasa_ocup_femenina_c2002` | numérica | Ocupación femenina (serie rotulada c2002) | 05 (base externa) | 
