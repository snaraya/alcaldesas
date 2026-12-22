library(tidyverse)
library(votosCL)

# Carga de base de datos de candidatos a alcalde


# Concejales --------------------------------------------------------------

# Carga de base de datos

## Candidatos --------------------------------------------------------------

concejales_candidatos <- elecciones_concejales |> 
  filter(!candidato %in% c("VOTOS NULOS", "VOTOS EN BLANCO")) |> 
  group_by(anio, comuna) |> 
  mutate(votos_validos = sum(votos)) |> 
  mutate(porc_votos = votos / votos_validos)

## Electos -----------------------------------------------------------------

concejales_candidatos |> 
  count(resultado_en_eleccion)

concejales_electos <- concejales_candidatos |> 
  filter(resultado_en_eleccion == "CONCEJAL")

concejales_electos |> 
  group_by(anio, sexo) |> 
  count() |> 
  pivot_wider(names_from = sexo, values_from = n)

# Total votos

colnames(concejales_electos)

total_comunal_concejales <- elecciones_concejales |> 
  group_by(anio, comuna) |> 
  mutate(total_votos = sum(votos)) |> 
  filter(candidato %in% c("VOTOS NULOS", "VOTOS EN BLANCO")) |> 
  select(anio, comuna, candidato, votos, total_votos) |> 
  mutate(porc_votos = votos / total_votos, 
         candidato = str_to_snake(candidato)) |> 
  select(-votos) |> 
  pivot_wider(names_from = candidato, values_from = porc_votos)



# Alcaldes ----------------------------------------------------------------


## Candidatos --------------------------------------------------------------

alcaldes_candidatos <- elecciones_alcalde |> 
  filter(!candidato %in% c("VOTOS NULOS", "VOTOS EN BLANCO")) |> 
  group_by(anio, comuna) |> 
  mutate(votos_validos = sum(votos)) |> 
  mutate(porc_votos = votos / votos_validos)

## Electos -----------------------------------------------------------------

alcaldes_candidatos |> 
  count(resultado_en_eleccion)

alcaldes_electos <- alcaldes_candidatos |> 
  filter(resultado_en_eleccion == "ALCALDE")

alcaldes_electos |> 
  group_by(anio, sexo) |> 
  count() |> 
  pivot_wider(names_from = sexo, values_from = n)

total_comunal_alcalde <- elecciones_alcalde |> 
  group_by(anio, comuna) |> 
  mutate(total_votos = sum(votos)) |> 
  filter(candidato %in% c("VOTOS NULOS", "VOTOS EN BLANCO")) |> 
  select(anio, comuna, candidato, votos, total_votos) |> 
  mutate(porc_votos = votos / total_votos, 
         candidato = str_to_snake(candidato)) |> 
  select(-votos) |> 
  pivot_wider(names_from = candidato, values_from = porc_votos)


# Guardar bases de datos --------------------------------------------------

write_rds(concejales_electos, "input/concejales_electos.rds")
write_rds(concejales_candidatos, "input/concejales_candidatos.rds")
write_rds(total_comunal_concejales, "input/concejales_total_comunal_votos.rds")

write_rds(alcaldes_electos, "input/alcaldes_electos.rds")
write_rds(alcaldes_candidatos, "input/alcaldes_candidatos.rds")
write_rds(total_comunal_alcalde, "input/alcaldes_total_comunal_votos.rds")
