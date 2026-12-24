
library(tidyverse)
library(readxl)

rm(list = ls())


# 2012 --------------------------------------------------------------------


participacion_2012 <- read_excel("input/participacion/2012_10_Alcaldes_DatosEleccion.xlsx",
                                 sheet = "Participación",
                                 skip = 6) |> janitor::clean_names()

colnames(participacion_2012)

participacion_2012_v <- participacion_2012 |> 
  mutate(comuna = str_replace(comuna, "ANTARTICA", "CABO DE HORNOS")) |> 
  group_by(comuna) |> 
  summarise(total_inscritos = sum(inscritos),
            total_votantes = sum(votantes)) |> 
  mutate(anio = 2012)


# 2016 --------------------------------------------------------------------

participacion_2016 <- read_excel("input/participacion/2016_10_Alcaldes_DatosEleccion.xlsx",
                                 sheet = "Participación",
                                 skip = 6) |> janitor::clean_names()

colnames(participacion_2016)

participacion_2016_v <- participacion_2016 |> 
  mutate(comuna = str_replace(comuna, "ANTARTICA", "CABO DE HORNOS")) |> 
  group_by(comuna) |> 
  summarise(total_inscritos = sum(inscritos),
            total_votantes = sum(votacion)) |> 
  mutate(anio = 2016)


# 2021 --------------------------------------------------------------------

participacion_2021 <- read_excel("input/participacion/2021_05_Alcaldes_Datos_Eleccion.xlsx",
                                 sheet = "Participación",
                                 skip = 6) |> janitor::clean_names()

colnames(participacion_2021)

participacion_2021_v <- participacion_2021 |> 
  mutate(comuna = str_replace(comuna, "ANTARTICA", "CABO DE HORNOS")) |> 
  mutate(comuna = str_remove(comuna, "\\(.*") |> str_trim()) |> 
  group_by(comuna) |> 
  summarise(total_inscritos = sum(inscritos),
            total_votantes = sum(votos)) |> 
  mutate(anio = 2021)


# 2024 --------------------------------------------------------------------


participacion_2024 <- read_excel("input/participacion/2024_10_Alcaldes_Datos_Eleccion.xlsx",
                                 sheet = "Participación",
                                 skip = 6) |> janitor::clean_names()

colnames(participacion_2024)

participacion_2024_v <- participacion_2024 |> 
  mutate(comuna = str_replace(comuna, "ANTARTICA", "CABO DE HORNOS")) |> 
  mutate(comuna = str_remove(comuna, "\\(.*") |> str_trim()) |> 
  group_by(comuna) |> 
  summarise(total_inscritos = sum(inscritos),
            total_votantes = sum(votos)) |> 
  mutate(anio = 2024)



# Unir bases --------------------------------------------------------------


base_general_participacion <- participacion_2012_v |> 
  full_join(participacion_2016_v) |> 
  full_join(participacion_2021_v) |> 
  full_join(participacion_2024_v)

base_general_participacion <- base_general_participacion |> 
  mutate(participacion = total_votantes / total_inscritos) |> 
  arrange(comuna, anio) |> 
  group_by(comuna) |> 
  mutate(participacion_lag = lag(participacion))

base_general_participacion <- base_general_participacion |> 
  mutate(comuna = replace_values(
    comuna,
    c("CABO DE HORNOS","CABO DE HORNOS Y ANTARTICA",
      "CABO DE HORNOS(EX-NAVARINO)") ~ "CABO DE HORNOS",
    c("AISEN", "AYSEN") ~ "AISEN",
    c("LLAILLAY", "LLAY-LLAY") ~ "LLAILLAY",
    c("TREGUACO", "TREHUACO") ~ "TREHUACO",
  )) |> 
  mutate(comuna = str_to_lower(stringi::stri_trans_general(comuna, "latin-ascii")))


write_rds(base_general_participacion, "input/participacion.rds")


