library(tidyverse)
library(labelled)


# BASE B1
# B1_candidaturas: una fila por persona candidata en cada elección (alcalde y concejal), 2004 a 2024. Es la base de origen.

# Alcaldesas --------------------------------------------------------------

alcaldes <- read_rds("input/alcaldes_candidatos.rds")


# Corrección de id_persona

alcaldes |> 
  group_by(partido) |> 
  count() |> 
  print(n = 100)

alcaldes_limpia <- alcaldes |> 
  mutate(cargo = "ALCALDE",
         sexo_fuente = "SERVEL, BASE TRAYECTORIAS",
         independiente = if_else(str_detect(partido, "^INDEPENDIENTE"), 1, 0),
         indep_fuera_pacto = if_else(independiente == 1 & 
                                       pacto %in% c("CANDIDATURA INDEPENDIENTE", 
                                                    "INDEPENDIENTES", 
                                                    "INDEPENDIENTES (FUERA DE PACTO)"), 1, 0),
         electo = if_else(resultado_en_eleccion == "ALCALDE", 1, 0),
         sexo = recode_values(sexo, 
                              "HOMBRE" ~ "H", 
                              "MUJER"  ~ "M"),
         partido = if_else(partido == "INDEPENDIENTE", "IND", partido)
         ) |> 
  select(cut = cod_comunal,
         comuna,
         region,
         anio,
         cargo,
         id_persona = id_candidato,
         nombre = candidato,
         sexo,
         sexo_fuente,
         partido,
         pacto = lista,
         independiente,
         indep_fuera_pacto,
         votos,
         pct_votos = porc_votos,
         electo
         #incumbente,
         #concejal_previo,
         #fue_alcaldesa_1992_2000
         )

independientes <- alcaldes_limpia |> 
  select(cut, comuna, anio, partido:indep_fuera_pacto)

# Incumbentes -------------------------------------------------------------

alcaldes_electos <- read_rds("input/alcaldes_electos.rds")

incumbentes <- alcaldes_electos |> 
  select(anio, comuna, id_persona = id_candidato) |> 
  filter(anio != 2024) |> 
  mutate(anio = case_when(
    anio == 2004 ~ 2008,
    anio == 2008 ~ 2012,
    anio == 2012 ~ 2016,
    anio == 2016 ~ 2021,
    anio == 2021 ~ 2024
  ),
  incumbente = 1) 
  
reeleccion <- alcaldes_limpia |> 
  select(anio, comuna, id_persona, nombre, electo) |> 
  left_join(incumbentes)

alcaldes_limpia <- alcaldes_limpia |> 
  left_join(reeleccion)

# Concejal electo de la comuna en la elección anterior

concejal <- read_rds("input/concejales_electos.rds")

concejal |> 
  group_by(anio) |> 
  count()

exp_concejal <- concejal |> 
  ungroup() |> 
  select(anio, cod_comunal, id_candidato, votos) |> 
  filter(anio != 2024) |> 
  mutate(anio_eleccion_municipal = case_when(
    anio == 2004 ~ 2008,
    anio == 2008 ~ 2012,
    anio == 2012 ~ 2016,
    anio == 2016 ~ 2021,
    anio == 2021 ~ 2024
  )) |> 
  select(-anio,
         anio_eleccion_municipal, cod_comunal, id_candidato, votos_concejal_electo = votos)

exp_cand_alcaldes <- alcaldes_limpia |> 
  select(anio, cut, id_persona, nombre) |> 
  left_join(exp_concejal,
            by = c("anio" = "anio_eleccion_municipal",
                   "cut" = "cod_comunal",
                   "id_persona" = "id_candidato")) |> 
  mutate(concejal_previo = if_else(!is.na(votos_concejal_electo), 1, 0)) |> 
  select(anio, cut, id_persona, concejal_previo)

alcaldes_limpia <- alcaldes_limpia |> 
  left_join(exp_cand_alcaldes)

# Experiencia anterior con alcaldesas en la comuna

cols <- c("comuna", "region", "cargo", "nombre", "sexo_fuente", "partido")

alcaldes_limpia <- alcaldes_limpia |>
  ungroup() |>
# Estandarización de nombres de columnas
  mutate(across(all_of(cols),
              ~str_to_lower(stringi::stri_trans_general(., "latin-ascii"))))

mujeres_municipales <- read_rds("input/mujeres_municipales_1992_2000.rds")

mujeres_municipales <- mujeres_municipales |> 
  select(comuna, id_persona) |> 
  distinct() |> 
  mutate(fue_alcaldesa_1992_2000 = 1)

alcaldes_limpia <- alcaldes_limpia |> 
  left_join(mujeres_municipales)

# Estandarización de nombres y variables dummy


alcaldes_limpia <- alcaldes_limpia |> 
  ungroup()|> 
  # Completar con 0
  mutate(incumbente = if_else(is.na(incumbente) & anio != 2004, 0, incumbente),
         fue_alcaldesa_1992_2000 = if_else(is.na(fue_alcaldesa_1992_2000), 0, fue_alcaldesa_1992_2000))



# Concejalas --------------------------------------------------------------


concejales <- read_rds("input/concejales_candidatos.rds")

concejales |> 
  group_by(pacto) |> 
  count() |> 
  print(n = 100)

concejales_limpia <- concejales |> 
  mutate(cargo = "CONCEJAL",
         sexo_fuente = "SERVEL, BASE TRAYECTORIAS",
         independiente = if_else(str_detect(partido, "^INDEPENDIENTE"), 1, 0),
         indep_fuera_pacto = if_else(independiente == 1 & 
                                       pacto %in% c("CANDIDATURA INDEPENDIENTE", 
                                                    "INDEPENDIENTES", 
                                                    "INDEPENDIENTES (FUERA DE PACTO)"), 1, 0),
         electo = if_else(resultado_en_eleccion == "CONCEJAL", 1, 0),
         sexo = recode_values(sexo, 
                              "HOMBRE" ~ "H", 
                              "MUJER"  ~ "M"),
         partido = if_else(partido == "INDEPENDIENTE", "IND", partido)
  ) |> 
  select(cut = cod_comunal,
         comuna,
         region,
         anio,
         cargo,
         id_persona = id_candidato,
         nombre = candidato,
         sexo,
         sexo_fuente,
         partido,
         pacto = lista,
         independiente,
         indep_fuera_pacto,
         votos,
         pct_votos = porc_votos,
         electo
         #incumbente,
         #concejal_previo,
         #fue_alcaldesa_1992_2000
  ) |> 
  ungroup() |> 
  # Estandarización de nombres de columnas
  mutate(across(all_of(cols), 
                ~str_to_lower(stringi::stri_trans_general(., "latin-ascii")))) 

independientes <- alcaldes_limpia |> 
  select(cut, comuna, anio, partido:indep_fuera_pacto)



# Incumbentes -------------------------------------------------------------

concejales_electos <- read_rds("input/concejales_electos.rds")

incumbentes <- concejales_electos |> 
  select(anio, comuna, id_persona = id_candidato) |> 
  filter(anio != 2024) |> 
  ungroup() |> 
  mutate(comuna = str_to_lower(stringi::stri_trans_general(comuna, "latin-ascii"))) |> 
  mutate(anio = case_when(
    anio == 2004 ~ 2008,
    anio == 2008 ~ 2012,
    anio == 2012 ~ 2016,
    anio == 2016 ~ 2021,
    anio == 2021 ~ 2024
  ),
  incumbente = 1) 

reeleccion <- concejales_limpia |> 
  select(anio, comuna, id_persona, nombre, electo) |> 
  left_join(incumbentes)

concejales_limpia <- concejales_limpia |> 
  left_join(reeleccion)

# Concejal previo

exp_cand_concejales <- concejales_limpia |> 
  select(anio, cut, id_persona, nombre) |> 
  left_join(exp_concejal,
            by = c("anio" = "anio_eleccion_municipal",
                   "cut" = "cod_comunal",
                   "id_persona" = "id_candidato")) |> 
  mutate(concejal_previo = if_else(!is.na(votos_concejal_electo), 1, 0)) |> 
  select(anio, cut, id_persona, concejal_previo)

concejales_limpia <- concejales_limpia |> 
  left_join(exp_cand_concejales)

# Alcaldesa en periodo 1992-2000

concejales_limpia <- concejales_limpia |> 
  left_join(mujeres_municipales)

# Estandarización de nombres y variables dummy

concejales_limpia <- concejales_limpia |> 
  ungroup() |>
  # Estandarización de nombres de columnas
  mutate(across(all_of(cols),
                ~str_to_lower(stringi::stri_trans_general(., "latin-ascii")))) |>
  # Completar con 0
  mutate(incumbente = if_else(is.na(incumbente) & anio != 2004, 0, incumbente),
         fue_alcaldesa_1992_2000 = if_else(is.na(fue_alcaldesa_1992_2000), 0, fue_alcaldesa_1992_2000))



# Base completa -----------------------------------------------------------

b1 <- bind_rows(alcaldes_limpia,
                concejales_limpia)

b1 <- b1 |> 
  arrange(cut, comuna, cargo, anio)

etiquetas <- readxl::read_xlsx("../Plantilla_base_alcaldesas_261005.xlsx",
                               sheet = "Diccionario")

variables <- colnames(b1)

etiquetas <- etiquetas |> 
  filter(Variable %in% variables) |> 
  select(Variable, Descripción)

labels <- etiquetas |>
  filter(Variable %in% names(b1)) |>
  select(Variable, Descripción) |>
  tibble::deframe() |>
  as.list()

var_label(b1) <- labels


# Corrección id_persona

correcciones <- read_xlsx("input/candidatos_dup.xlsx")

b1 <- b1 |>
  rows_update(
    correcciones,
    by = c("comuna", "anio", "nombre")
  )

rm(correcciones)


b1 <- b1 |>
  mutate(across(c(incumbente, concejal_previo),
                ~ if_else(id_persona > 2000000, 0, .x)))

# Guardar B1

write_rds(b1, "data/B1_candidaturas.rds")
writexl::write_xlsx(b1, "data/B1_candidaturas.xlsx")
haven::write_dta(b1, "data/B1_candidaturas.dta")
haven::write_sav(b1, "data/B1_candidaturas.sav")
