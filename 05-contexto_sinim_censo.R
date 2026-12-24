
# SINIM -------------------------------------------------------------------

#pak::pak("robsalasco/sinimr")

library(tidyverse)
library(sinimr)
library(sjmisc)
library(labelled)
library(arrow)
library(janitor)


rm(list = ls())


# Base de datos B2

b2_comuna <- read_rds("data/B2_panel_comunas.rds")

anios <- c(2004, 2008, 2012, 2016, 2021, 2024)
anios_tmenos1 <- c(2003, 2007, 2011, 2015, 2020, 2023)

# Población ----

search_sinim_vars("población comunal")

poblacion <- get_sinim(826, anios_tmenos1)

poblacion <- poblacion |> 
  select(cut = code,
         anio = year,
         poblacion = value) |> 
  mutate(anio = as.numeric(anio) +1)


# Población rural ----

search_sinim_vars("población rural")

poblacion_rural <- get_sinim(835, anios)

head(poblacion_rural)

poblacion_rural <- poblacion_rural |>
  select(cut = code,
         anio = year,
         pct_rural_c2002 = value) |>
  mutate(pct_rural_c2002 = pct_rural_c2002 / 100,
         anio = as.numeric(anio))

# Pobreza ----

search_sinim_vars("pobreza")

pobreza_casen <- get_sinim(744, anios)

head(pobreza_casen)

pobreza_casen <- pobreza_casen |> 
  select(cut = code,
         anio = year,
         pobreza = value) |> 
  mutate(pobreza = pobreza / 100,
         anio = as.numeric(anio))

# Gasto municipal per cápita ----

search_sinim_vars("gastos municipales")

gastos_municipales <- get_sinim(1093, anios_tmenos1)

head(gastos_municipales)

gastos_municipales <- gastos_municipales |> 
  select(cut = code,
         anio = year,
         gasto_municipal = value) |> 
  mutate(anio = as.numeric(anio) + 1)

# Dependencia del FCM ----

search_sinim_vars("fondo común")

dependencia <- get_sinim(1272, anios_tmenos1)

head(dependencia)

dependencia <- dependencia |> 
  select(cut = code,
         anio = year,
         dependencia_fcm = value) |> 
  mutate(anio = as.numeric(anio) + 1,
         dependencia_fcm = dependencia_fcm / 100,)


# Distancia capital regional ----


search_sinim_vars("distancia")

distancia <- get_sinim(824, anios)

head(distancia)

distancia <- distancia |> 
  select(cut = code,
         anio = year,
         distancia_capital_regional = value) |> 
  mutate(anio = as.numeric(anio))

# Unir variables 

sinim <- b2_comuna |> 
  select(1:4) |> 
  left_join(poblacion) |> 
  left_join(poblacion_rural) |> 
  left_join(pobreza_casen) |> 
  left_join(gastos_municipales) |> 
  left_join(dependencia) |> 
  left_join(distancia)

sinim <- sinim |> 
  mutate(gasto_municipal_pc = gasto_municipal / poblacion) |> 
  select(-c(gasto_municipal))

base_completa <- b2_comuna |> 
  left_join(sinim)

# Censo 2024 ----

censo_24 <- open_dataset("input/contexto/personas_censo2024.parquet")

censo_24 <- censo_24 |> 
  mutate(comuna = if_else(comuna == 12202, 12201, comuna))

# Población rural

poblacion_rural <- censo_24 |>
  group_by(comuna, area) |>
  count() |>
  collect() |>
  mutate(area = if_else(area == 1, "urbano", "rural")) |>
  pivot_wider(names_from = area, values_from = n, values_fill = 0) |>
  mutate(poblacion = urbano + rural,
         pct_rural_c2024 = rural / poblacion)

# Población indígena

poblacion_indigena <- censo_24 |> 
  mutate(p28_autoid_pueblo = if_else(p28_autoid_pueblo == 1, "si_ident_ind", "no_ident_ind")) |> 
  group_by(comuna, p28_autoid_pueblo) |> 
  count() |> 
  collect() |> 
  pivot_wider(names_from = p28_autoid_pueblo, values_from = n) |> 
  mutate(poblacion = no_ident_ind + si_ident_ind,
         pct_indigena_c2024 = si_ident_ind / poblacion)

# Años promedio de escolaridad, población +18

escolaridad_promedio <- censo_24 |> 
  filter(edad >= 18 & escolaridad != -99) |> 
  group_by(comuna) |> 
  summarise(escolaridad_18mas_c2024 = mean(escolaridad)) |> 
  collect()

# Mujeres + 25 con educación superior / mujeres + 25

pob_mujeres <- censo_24 |> 
  filter(edad >= 25 & sexo == 2) |> 
  group_by(comuna) |> 
  count(name = "poblacion_mujeres") |> 
  collect()

mujeres_ed_sup <- censo_24 |> 
  filter(edad >= 25 & sexo == 2 & cine11 %in% c(8,9,10,11)) |> 
  group_by(comuna) |> 
  count(name = "poblacion_mujeres_ed_sup") |> 
  collect()

pct_mujeres_ed_superior <- pob_mujeres |> 
  left_join(mujeres_ed_sup) |> 
  mutate(pct_mujeres_educ_sup_c2024 = poblacion_mujeres_ed_sup / poblacion_mujeres)

# Ocupación

ocupadas <- censo_24 |> 
  filter(sexo == 2 & sit_fuerza_trabajo == 1) |> 
  group_by(comuna) |> 
  count(name = "ocupadas") |> 
  collect()

mayores_15 <- censo_24 |> 
  filter(edad >= 15 & sexo == 2) |> 
  group_by(comuna) |> 
  count(name = "mayores_15") |> 
  collect()

ocupadas_mayor_15 <- ocupadas |> 
  left_join(mayores_15) |> 
  mutate(tasa_ocup_femenina_c2024 = ocupadas / mayores_15)

# Base Censo

base_censo <- poblacion_rural |> 
  left_join(poblacion_indigena) |> 
  left_join(escolaridad_promedio) |> 
  left_join(pct_mujeres_ed_superior) |> 
  left_join(ocupadas_mayor_15)

base_censo <- base_censo |> 
  select(comuna, ends_with("c2024")) |> 
  rename(cut = comuna)

## Censo 2002 ----

censo_2002 <- read_xlsx("../Data_panel_clean_new4may.xlsx")

colnames(censo_2002)

censo_2002 <- censo_2002 |> 
  select(cut = codigo_comuna, anio = year,
         pct_indigena_c2002 = porcentaje_indigena,
         escolaridad_18mas_c2002 = escolaridad_promedio_18mas,
         pct_mujeres_educ_sup_c2002 = porcentaje_educ_sup_mujeres,
         tasa_ocup_femenina_c2002 = empleo_femenino)



# Plantilla base alcaldesas -----------------------------------------------


base_alcaldes <- read_rds("data/B1_candidaturas.rds") |> 
  filter(cargo == "alcalde" & electo == 1)

base_completa <- base_completa |> 
  left_join(base_alcaldes) |> 
  left_join(base_censo) |> 
  left_join(censo_2002)

colnames(base_completa)

base_completa <- base_completa |> 
  select(cut:ciclo,
         id_persona:fue_alcaldesa_1992_2000,
         n_cand:distancia_capital_regional,
         gasto_municipal_pc,
         pct_rural_c2024:tasa_ocup_femenina_c2024,
         pct_indigena_c2002:tasa_ocup_femenina_c2002)

etiquetas <- readxl::read_xlsx("../Plantilla_base_alcaldesas_261005.xlsx",
                               sheet = "Diccionario")

variables <- colnames(base_completa)

etiquetas <- etiquetas |> 
  filter(Variable %in% variables) |> 
  select(Variable, Descripción)

labels <- etiquetas |>
  filter(Variable %in% names(base_completa)) |>
  select(Variable, Descripción) |>
  tibble::deframe() |>
  as.list()

var_label(base_completa) <- labels

base_completa <- base_completa |> 
  select(-c(sexo_fuente, incumbente, electo))

base_completa <- base_completa |> 
  group_by(comuna) |> 
  fill(
    pct_rural_c2024:tasa_ocup_femenina_c2024,
    .direction = "updown"
  )

base_completa <- base_completa |> 
  mutate(across(incumbente_postula:incumbente_mujer_reelecta, ~if_else(is.na(.), 0, .)))

colnames(base_completa)

base_completa <- base_completa |> 
  rename(nombre_alcalde = nombre,
         sexo_alcalde = sexo,
         partido_alcalde = partido,
         pacto_alcalde = pacto,
         votos_alcalde = votos,
         pct_votos_alcalde = pct_votos)

write_rds(base_completa, "data/B2_panel_comunas_contexto.rds")
writexl::write_xlsx(base_completa, "data/B2_panel_comunas_contexto.xlsx")
haven::write_dta(base_completa, "data/B2_panel_comunas_contexto.dta")
haven::write_sav(base_completa, "data/B2_panel_comunas_contexto.sav")
