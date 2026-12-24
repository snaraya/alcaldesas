
library(tidyverse)
library(readxl)

rm(list = ls())


# B2_panel_comuna: una fila por comuna y elección, 2004 a 2024. Se calcula desde B1 con un script; no se llena a mano, salvo las variables de contexto.

# Identificación comunal --------------------------------------------------

identificacion_comunal <- read_rds("data/B1_candidaturas.rds") |> 
  select(cut,
         comuna,
         region, anio) |> 
  distinct() |> 
  group_by(comuna) |> 
  mutate(ciclo = 1:n()) |> 
  arrange(comuna, anio)

# Corrección de id_persona

candidaturas <- read_rds("data/B1_candidaturas.rds")

correcciones <- read_xlsx("input/candidatos_dup.xlsx")

candidaturas <- candidaturas |>
  rows_update(
    correcciones,
    by = c("comuna", "anio", "nombre")
  )

rm(correcciones)

# Resultado ---------------------------------------------------------------

## Candidaturas a alcaldesa ----

n_candidaturas <- candidaturas |> 
  filter(cargo == "alcalde") |> 
  group_by(anio, comuna, sexo) |> 
  count() |> 
  pivot_wider(names_from = sexo, values_from = n, values_fill = 0) |> 
  mutate(n_cand = sum(H, M),
         n_cand_mujeres = M,
         pct_cand_mujeres = n_cand_mujeres / n_cand) |> 
  select(anio, comuna, n_cand:pct_cand_mujeres)

electo_alcaldesa <- candidaturas |> 
  filter(cargo == "alcalde") |> 
  select(anio, comuna, sexo, incumbente) |> 
  mutate(variable = paste0(sexo, "_", incumbente)) |> 
  select(-sexo) |> 
  distinct() |> 
  pivot_wider(names_from = variable, values_from = incumbente, values_fill = 0) |> 
  select(anio, comuna,
         incumbente_mujer = M_1)

n_candidaturas <- n_candidaturas |> 
  left_join(electo_alcaldesa) |> 
  rowwise() |> 
  mutate(n_cand_mujeres_nuevas = n_cand_mujeres - incumbente_mujer,
         pct_cand_mujeres_nuevas = n_cand_mujeres_nuevas / (n_cand - incumbente_mujer)) |> 
  mutate(alguna_candidata = if_else(n_cand_mujeres != 0, 1, 0)) |> 
  select(-incumbente_mujer)

alcaldesas <- candidaturas |> 
  filter(cargo == "alcalde" & electo == 1) |> 
  select(anio, comuna, sexo) |> 
  mutate(alcaldesa_electa = if_else(sexo == "H", 0, 1)) |> 
  select(-sexo)

n_candidaturas <- identificacion_comunal |> 
  left_join(n_candidaturas) |> 
  left_join(alcaldesas)

rm(alcaldesas, identificacion_comunal, electo_alcaldesa)

## Candidaturas a concejala ----

candidatas_concejalas <- candidaturas |> 
  filter(cargo == "concejal") |> 
  group_by(anio, comuna, sexo) |>
  count() |> 
  pivot_wider(names_from = sexo, values_from = n, values_fill = 0) |> 
  mutate(n_candidatos_concejales = H + M,
         n_cand_concejalas = M,
         pct_cand_concejalas = n_cand_concejalas / n_candidatos_concejales) |> 
  select(anio, comuna, n_cand_concejalas, pct_cand_concejalas)

concejalas_electas <-  candidaturas |> 
  filter(cargo == "concejal") |> 
  group_by(anio, comuna, sexo, electo) |>
  count() |> 
  ungroup() |> 
  mutate(variable = paste0(sexo, "_", electo)) |> 
  select(-c(sexo, electo)) |> 
  distinct() |> 
  pivot_wider(names_from = variable, values_from = n, values_fill = 0) |> 
  select(anio, comuna, n_concejalas_electas = M_1)

base_candidatas <- n_candidaturas |> 
  left_join(candidatas_concejalas) |> 
  left_join(concejalas_electas)

rm(candidatas_concejalas, concejalas_electas, n_candidaturas)

# Tratamiento -------------------------------------------------------------

alcaldesas_1992_2000 <- read_rds("input/mujeres_municipales_1992_2000.rds")

## Año primera alcaldesa ----

primera_alcaldesa <- alcaldesas_1992_2000 |> 
  group_by(anio, comuna) |> 
  mutate(anio_primera_alcaldesa = anio) |> 
  select(anio, comuna, anio_primera_alcaldesa)

primera_alcaldesa_post_2000 <- candidaturas |> 
  filter(cargo == "alcalde" & electo == 1 & sexo == "M") |> 
  group_by(comuna) |> 
  mutate(anio_primera_alcaldesa = anio) |> 
  select(anio, comuna, anio_primera_alcaldesa) |> 
  full_join(primera_alcaldesa) |> 
  arrange(comuna, anio) |> 
  slice(1) |> 
  complete(
    anio = c(1992, 1996, 2000, 2004, 2008, 2012, 2016, 2021, 2024)) |> 
  ungroup() |> 
  group_by(comuna) |> 
  fill(anio_primera_alcaldesa, .direction = "downup") |> 
  mutate(anio_primera_alcaldesa = if_else(!is.na(anio_primera_alcaldesa),
                                          anio_primera_alcaldesa,
                                          0))

alcaldesas_2000 <- alcaldesas_1992_2000 |> 
  select(comuna, anio, sexo)

alcaldes_electos <- candidaturas |> 
  filter(cargo == "alcalde" & electo == 1) |> 
  select(comuna, anio, sexo) |> 
  full_join(alcaldesas_2000) |> 
  arrange(comuna, anio) |> 
  group_by(comuna) |>
  complete(
    anio = c(1992, 1996, 2000),
    fill = list(id_persona = NA_integer_, sexo = "H")) |>
  ungroup()

experiencia_mujeres_alcaldesas <- alcaldes_electos |> 
  group_by(comuna) |>
  mutate(alcaldesa_anterior = if_else(lag(sexo) == "M", 1, 0, missing = 0),
         n_alcaldesas_previas = lag(cumsum(sexo == "M"))) |> 
  filter(anio > 2000) |> 
  select(anio, comuna, alcaldesa_anterior, n_alcaldesas_previas)

experiencia_mujeres_alcaldesas <- experiencia_mujeres_alcaldesas |> 
  left_join(primera_alcaldesa_post_2000)

base_candidatas <- base_candidatas |> 
  left_join(experiencia_mujeres_alcaldesas)

rm(alcaldesas_1992_2000, primera_alcaldesa, alcaldes_electos, experiencia_mujeres_alcaldesas, alcaldesas_2000, primera_alcaldesa_post_2000)

## Incumbencia ----

municipales_2000 <- read_rds("input/municipales_2000.rds")

municipales_2000 <- municipales_2000 |> 
  select(comuna, anio, id_persona, sexo, votos)

incumbentes <- candidaturas |> 
  filter(cargo == "alcalde" & electo == 1) |> 
  select(anio, comuna, id_persona, sexo, votos) |> 
  full_join(municipales_2000) |> 
  arrange(comuna, anio) |> 
  rename(id_incumbente = id_persona,
         sexo_incumbente = sexo,
         votos_incumbente = votos) |> 
  filter(anio != 2024) |> 
  mutate(anio = case_when(
    anio == 2000 ~ 2004,
    anio == 2004 ~ 2008,
    anio == 2008 ~ 2012,
    anio == 2012 ~ 2016,
    anio == 2016 ~ 2021,
    anio == 2021 ~ 2024),
    incumbente = 1
  )

candidaturas_alcalde <- candidaturas |>
  filter(cargo == "alcalde") |> 
  select(anio, comuna, id_persona, sexo, votos, electo) |> 
  full_join(municipales_2000) |> 
  arrange(comuna, anio) 

incumbencia <- candidaturas_alcalde |> 
  left_join(incumbentes, by = c("id_persona" = "id_incumbente",
                                     "anio" = "anio",
                                     "comuna" = "comuna")) |> 
  rename(incumbente_postula = incumbente) |> 
  mutate(incumbente_mujer_postula = if_else(sexo_incumbente == "M" & 
                                              incumbente_postula == 1, 1, 0),
         incumbente_reelecto = if_else(electo == 1 & incumbente_postula == 1, 1, 0),
         incumbente_mujer_reelecta = if_else(sexo_incumbente == "M" & 
                                               incumbente_reelecto == 1, 1, 0)) |> 
  filter(incumbente_postula == 1)  # Reemplazas NA con 0 en B2
  
colnames(incumbencia)
  
incumbencia <- incumbencia |> 
  select(anio, comuna, incumbente_postula:incumbente_mujer_reelecta)

base_candidatas <- base_candidatas |> 
  left_join(incumbencia)

rm(incumbencia, municipales_2000, incumbentes, candidaturas_alcalde)


# Unica candidatura -------------------------------------------------------

unica_candidatura <- candidaturas |>
  filter(cargo == "alcalde") |> 
  group_by(anio, comuna) |> 
  select(anio, comuna, id_persona, sexo) |> 
  count() |> 
  mutate(unica_candidatura = if_else(n == 1, 1, 0)) |> 
  select(anio, comuna, unica_candidatura)

base_candidatas <- base_candidatas |> 
  left_join(unica_candidatura)

rm(unica_candidatura)

# Margen de victoria ------------------------------------------------------

votos <- candidaturas |>
  filter(cargo == "alcalde") |> 
  select(anio, comuna, id_persona, votos, pacto, indep_fuera_pacto)

margen_victoria <- candidaturas |>
  filter(cargo == "alcalde") |> 
  select(anio, comuna, id_persona, votos) |> 
  group_by(anio, comuna) |> 
  arrange(anio, comuna, -votos) |> 
  mutate(lugar = 1:n(),
         total_votos = sum(votos),
,         variable = case_when(
           lugar == 1 ~ "primer_lugar",
           lugar == 2 ~ "segundo_lugar",
         )) |> 
  filter(lugar %in% c(1,2)) |> 
  mutate(pct_votos = votos / total_votos) |> 
  select(-c(id_persona, lugar, votos, total_votos)) |> 
  pivot_wider(names_from = variable, values_from = pct_votos) |> 
  mutate(margen_victoria = primer_lugar - segundo_lugar)

## Votaciones por sector ----

votos_sector_politico <- votos |>
  mutate(
    izquierda_derecha = case_when(
      # 2004
      anio == 2004 & pacto %in% c("A", "C") ~ "izquierda",
      anio == 2004 & pacto == "B" ~ "derecha",
      
      # 2008
      anio == 2008 & pacto %in% c("C", "D", "F") ~ "izquierda",
      anio == 2008 & pacto == "E" ~ "derecha",
      
      # 2012
      anio == 2012 & pacto %in% c("A", "C", "E", "F", "G") ~ "izquierda",
      anio == 2012 & pacto == "H" ~ "derecha",
      
      # 2016
      anio == 2016 & pacto %in% c("C", "E", "K", "M", "O", "P", "R") ~ "izquierda",
      anio == 2016 & pacto %in% c("F", "I") ~ "derecha",
      
      # 2021
      anio == 2021 & pacto %in% c("K", "M", "XS", "XU", "XY", "XZ", "ZB") ~ "izquierda",
      anio == 2021 & pacto %in% c("XE", "XO", "XX", "YC") ~ "derecha",
      
      # 2024
      anio == 2024 & pacto %in% c("B", "H", "K") ~ "izquierda",
      anio == 2024 & pacto %in% c("F", "Y", "Z") ~ "derecha",
      
      TRUE ~ NA_character_
    )
  )

pct_votos_sector_pol <- votos_sector_politico |> 
  group_by(anio, comuna) |> 
  mutate(votos_totales = sum(votos)) |> 
  ungroup() |> 
  mutate(sector_politico = case_when(
    izquierda_derecha == "izquierda" ~ "izquierda",
    izquierda_derecha == "derecha" ~ "derecha",
    indep_fuera_pacto == 1 ~ "indep"
  )) |> 
  select(-c(indep_fuera_pacto, izquierda_derecha, id_persona, pacto)) |> 
  group_by(anio, comuna, sector_politico, votos_totales) |> 
  summarise(votos_sector = sum(votos)) |> 
  pivot_wider(names_from = sector_politico, values_from = votos_sector, values_fill = 0) |> 
  select(-`NA`) |> 
  mutate(pct_voto_derecha = derecha / votos_totales,
         pct_voto_izquierda = izquierda / votos_totales,
         pct_voto_indep = indep / votos_totales) # Falta lag

base_votos <- margen_victoria |> 
  left_join(pct_votos_sector_pol |> 
              select(anio, pct_voto_derecha:pct_voto_indep))

rm(votos_sector_politico, pct_votos_sector_pol, margen_victoria)

## Participación ----

participacion <- read_rds("input/participacion.rds")

participacion <- participacion |> 
  select(anio, comuna, participacion_lag) 

## Votos ----

votos_no_val <- read_rds("input/alcaldes_total_comunal_votos.rds")

votos_no_val <- votos_no_val |>
  mutate(comuna = replace_values(
    comuna,
    c("CABO DE HORNOS","CABO DE HORNOS Y ANTARTICA",
      "CABO DE HORNOS(EX-NAVARINO)") ~ "CABO DE HORNOS",
    c("AISEN", "AYSEN") ~ "AISEN",
    c("LLAILLAY", "LLAY-LLAY") ~ "LLAILLAY",
    c("TREGUACO", "TREHUACO") ~ "TREHUACO",
  )) |> 
  mutate(comuna = str_to_lower(stringi::stri_trans_general(comuna, "latin-ascii")))

votos_no_val <- votos_no_val |> 
  mutate(pct_nulos_blancos = votos_en_blanco + votos_nulos) |> 
  select(anio, comuna, pct_nulos_blancos)

base_votos <- base_votos |> 
  left_join(votos_no_val)

base_votos <- base_votos |> 
  select(-c(primer_lugar, segundo_lugar)) |> 
  group_by(comuna) |> 
  mutate(across(margen_victoria:pct_nulos_blancos, ~lag(.))) |> 
  arrange(comuna, anio)

colnames(base_votos)

base_votos <- base_votos |> 
  rename(margen_victoria_lag = margen_victoria,
         pct_voto_derecha_lag = pct_voto_derecha,
         pct_voto_izquierda_lag = pct_voto_izquierda,
         pct_voto_indep_lag = pct_voto_indep,
         pct_nulos_blancos_lag = pct_nulos_blancos) |> 
  left_join(participacion)

rm(votos_no_val)

## Reglas ----

base_candidatas <- base_candidatas |> 
  mutate(limite_reeleccion = if_else(anio > 2020, 1, 0),
         voto_obligatorio = if_else(anio > 2023, 1, 0)) |> 
  left_join(base_votos)

base_candidatas <- base_candidatas |> 
  mutate(across(incumbente_postula:incumbente_mujer_reelecta, ~if_else(is.na(.), 0, .)))

base_candidatas <- base_candidatas |> 
  mutate(n_cand_mujeres_nuevas = n_cand_mujeres - incumbente_mujer_postula,
         pct_cand_mujeres_nuevas = n_cand_mujeres_nuevas / (n_cand - incumbente_mujer_postula))

base_candidatas <- base_candidatas |> 
  mutate(anio_primera_alcaldesa = if_else(is.na(anio_primera_alcaldesa), 0, anio_primera_alcaldesa))


## Comuna contó con alcaldesa en los años 1992-2000 ----

base_candidatas <- base_candidatas |> 
  mutate(alcaldesa_1992_2000 = if_else(anio_primera_alcaldesa %in% c(1992, 1996, 2000), 1, 0))

## Alcaldesa por reemplazo ----

base_candidatas <- base_candidatas |> 
  mutate(alcaldesa_por_reemplazo = case_when(
    # https://www.elmostrador.cl/dia/2020/07/01/concejala-udi-se-convierte-en-la-nueva-alcaldesa-de-tiltil-tras-fallecimiento-del-anterior-jefe-comunal/
    comuna == "tiltil" & anio == 2021 ~ 1,
    # https://www.biobiochile.cl/noticias/nacional/region-de-los-lagos/2021/12/27/alcaldesa-suplente-asumira-en-dalcahue-tras-destitucion-de-exjefe-comunal-por-conduccion-en-ebriedad.shtml
    comuna == "dalcahue" & anio == 2024 ~ 1,
    # https://talaganteonline.cl/2022/07/12/zandra-maulen-jofre-asume-la-alcaldia-de-el-monte-a-diez-dias-del-tragico-deceso-de-francisco-gomez-ramirez/
    comuna == "el monte" & anio == 2024 ~ 1,
    T ~ NA
  ))


# Guardar base ------------------------------------------------------------

write_rds(base_candidatas, "data/B2_panel_comunas.rds")

