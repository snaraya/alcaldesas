library(tidyverse)
library(readxl)


# Elecciones municipales 1992 - 2000 --------------------------------------

df_municipales <- read_xlsx("input/resultados_municipales_1992_2000.xlsx") |> 
  janitor::clean_names()

colnames(df_municipales)

df_municipales <- df_municipales |> 
  select(ano_de_eleccion, id_region, region, distrito, comuna,
         candidato_a, nombres, primer_apellido = apellido_paterno,
         segundo_apellido = apellido_materno, electo = electo_a, votos_totales)

df_municipales <- df_municipales |> 
  group_by(across(ano_de_eleccion:electo)) |> 
  summarise(votos_totales = sum(votos_totales)) |> 
  ungroup()



# Unir con base de trayectoria

df_trayectoria <- read_xlsx("input/trayectoria_candidato.xlsx", skip = 6) |> 
  janitor::clean_names()

df_trayectoria <- df_trayectoria |> 
  filter(ano %in% c(1992, 1996, 2000) & eleccion == "CONCEJALES")

df_trayectoria <- df_trayectoria |> 
  select(ano, region, id_candidato, candidato_nombres, candidato_apellidos, 
         lista = letra, sexo, rango_etario, pacto, partido, resultado_en_eleccion) |> 
  mutate(candidato = paste(candidato_nombres, candidato_apellidos))

# Join

df_municipales_completa <- df_municipales |> 
  mutate(candidato = if_else(is.na(nombres), NA_character_,
                             paste(nombres, primer_apellido, segundo_apellido))) |> 
  select(-c(candidato_a:segundo_apellido)) |> 
  left_join(df_trayectoria, by = c("ano_de_eleccion"="ano",
                                   "region"="region",
                                   "candidato"="candidato"))

colnames(df_municipales_completa)

df_municipales_completa <- df_municipales_completa |> 
  select(anio = ano_de_eleccion,
         id_region, region, distrito, comuna,
         id_candidato, candidato, sexo, rango_etario, lista, pacto, partido,
         votos_totales, electo, resultado_en_eleccion)

df_municipales_completa |> 
  count(resultado_en_eleccion)


# Base de datos sólo de mujeres electas como alcaldesas:

df_mujeres <- df_municipales_completa |> 
  filter(resultado_en_eleccion %in% c("ALCALDE",
                                      "ALCALDE 2 AÑOS PRIMER PERIODO",
                                      "ALCALDE 2 AÑOS SEGUNDO PERIODO" )) |> 
  select(anio, comuna, id_candidato, candidato, sexo, rango_etario, lista, pacto, partido,
         votos_totales, resultado_en_eleccion)

df_mujeres <- df_mujeres |>
  mutate(comuna = replace_values(
    comuna,
    c("CABO DE HORNOS","CABO DE HORNOS Y ANTARTICA","CABO DE HORNOS(EX-NAVARINO)") ~ "CABO DE HORNOS",
    c("AISEN", "AYSEN") ~ "AISEN",
    c("LLAILLAY", "LLAY-LLAY") ~ "LLAILLAY",
    c("TREGUACO", "TREHUACO") ~ "TREHUACO",
  ))


load("input/codigos_comunales.rda")

df_mujeres <- df_mujeres |>
  left_join(codigos_comunales, by = "comuna") |>
  rename(cod_comunal = codigo) |>
  relocate(cod_comunal, .after = comuna)

# comunas_rev <- df_mujeres |>
#   select(comuna, cod_comunal) |>
#   distinct()

colnames(df_mujeres)

cols <- c("comuna", "candidato", "pacto", "partido")

df_mujeres |> 
  count(resultado_en_eleccion)

df_mujeres <- df_mujeres |>
  mutate(across(all_of(cols), ~ str_to_lower(
    stringi::stri_trans_general(., "latin-ascii")
  ))) |>
  mutate(sexo   = recode_values(sexo, "HOMBRE" ~ "H", 
                                "MUJER"  ~ "M"),
         electo = if_else(resultado_en_eleccion %in% c("ALCALDE",
                                                       "ALCALDE 2 AÑOS PRIMER PERIODO",
                                                       "ALCALDE 2 AÑOS SEGUNDO PERIODO"), 1, 0)) |> 
  select(cut = cod_comunal,
         comuna,
         anio,
         id_persona = id_candidato,
         nombre = candidato,
         sexo,
         lista,
         pacto,
         partido,
         votos = votos_totales,
         electo)

df_elecciones_2000 <- df_mujeres |> 
  filter(anio == 2000)

df_mujeres <- df_mujeres |> 
  filter(sexo == "M")


write_rds(df_mujeres, "input/mujeres_municipales_1992_2000.rds")
write_rds(df_elecciones_2000, "input/municipales_2000.rds")
writexl::write_xlsx(df_mujeres, "input/mujeres_municipales_1992_2000.xlsx")
